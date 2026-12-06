// SPDX-FileCopyrightText: 2025 Atay Özcan <atay@oezcan.me>
// SPDX-License-Identifier: GPL-3.0-or-later
//! Talk to `polkit-agent-helper-1` to satisfy polkit's cookie validation.
//!
//! Modern systemd-based distros ship `polkit-agent-helper-1` mode `755`
//! (NOT setuid) and route auth via `/run/polkit/agent-helper.socket`.
//! The socket is `Accept=yes`, so each connection spawns a per-request
//! `polkit-agent-helper@<n>.service` running helper-1 as root.
//!
//! Wire protocol (empirically determined; matches polkit upstream
//! `--socket-activated` mode):
//! ```text
//! → <user>\n<cookie>\n
//! ← PAM_PROMPT_ECHO_OFF Password:    (or other PAM_* lines, ignored)
//! ← PAM_TEXT_INFO ...
//! ← PAM_ERROR_MSG ...
//! ← SUCCESS    or    FAILURE
//! ```
//!
//! Because `pam_sentinel.so` short-circuits to `PAM_SUCCESS` via the
//! agent socket bypass, the PAM stack inside helper-1 should never
//! prompt — we just consume the stream until `SUCCESS`/`FAILURE`.

use anyhow::{Context, Result};
use log::{debug, warn};
use std::path::Path;
use std::process::Stdio;
use std::time::Duration;
use tokio::io::{AsyncBufReadExt, AsyncRead, AsyncWrite, AsyncWriteExt, BufReader};
use tokio::net::UnixStream;
use tokio::process::Command;

const HELPER_SOCKET_PATH: &str = "/run/polkit/agent-helper.socket";
const DEBIAN_HELPER_PATH: &str = "/usr/lib/polkit-1/polkit-agent-helper-1";

/// Hard cap on how long we'll wait for helper-1 to emit SUCCESS/FAILURE.
/// In normal operation helper-1 returns within tens of milliseconds:
/// pam_sentinel.so's bypass check is sub-second and PAM has nothing
/// else to do. Anything past 10 s indicates a hung helper-1 (sandbox
/// config mismatch, blocked socket, dead PAM module) and we'd rather
/// fail this auth than block the agent task forever.
const HELPER1_TIMEOUT: Duration = Duration::from_secs(10);

pub struct Run<'a> {
    pub username: &'a str,
    pub cookie: &'a str,
}

pub async fn run(args: Run<'_>) -> Result<bool> {
    // Test seam: short-circuit for `tests/agent_flow.rs`. We don't
    // have a real polkit-agent-helper.socket in CI / unit tests; this
    // env var lets the test harness assert the agent's pre-helper-1
    // state-machine end-to-end without the polkit dependency.
    if let Ok(canned) = std::env::var("SENTINEL_TEST_HELPER1_OUTCOME") {
        log::debug!("helper1::run: short-circuit via SENTINEL_TEST_HELPER1_OUTCOME={canned}");
        return Ok(canned == "SUCCESS");
    }
    match tokio::time::timeout(HELPER1_TIMEOUT, run_inner(args)).await {
        Ok(res) => res,
        Err(_) => {
            warn!(
                "polkit-agent-helper-1 did not produce a verdict within {:?}; \
                 treating as FAILURE",
                HELPER1_TIMEOUT
            );
            Ok(false)
        }
    }
}

async fn run_inner(args: Run<'_>) -> Result<bool> {
    if !Path::new(HELPER_SOCKET_PATH).exists() {
        let mut child = Command::new(DEBIAN_HELPER_PATH)
            .arg(args.username)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .kill_on_drop(true)
            .spawn()
            .with_context(|| format!("spawn {DEBIAN_HELPER_PATH}"))?;
        let mut stdin = child.stdin.take().context("missing helper stdin")?;
        let stdout = child.stdout.take().context("missing helper stdout")?;
        stdin
            .write_all(format!("{}\n", args.cookie).as_bytes())
            .await
            .context("write cookie")?;
        stdin.flush().await.context("flush cookie")?;
        let verdict = read_verdict(stdout, &mut stdin).await?;
        drop(stdin);
        let status = child.wait().await.context("wait for helper")?;
        return Ok(verdict && status.success());
    }

    let stream = UnixStream::connect(HELPER_SOCKET_PATH)
        .await
        .with_context(|| format!("connect {HELPER_SOCKET_PATH}"))?;

    let (reader, mut writer) = stream.into_split();
    writer
        .write_all(format!("{}\n{}\n", args.username, args.cookie).as_bytes())
        .await
        .context("write user/cookie")?;
    writer.flush().await.context("flush")?;

    read_verdict(reader, &mut writer).await
}

async fn read_verdict<R: AsyncRead + Unpin, W: AsyncWrite + Unpin>(
    reader: R,
    writer: &mut W,
) -> Result<bool> {
    let mut reader = BufReader::new(reader);
    let mut line = String::new();
    let mut verdict: Option<bool> = None;

    loop {
        line.clear();
        let n = reader.read_line(&mut line).await.context("read helper-1")?;
        if n == 0 {
            break;
        }
        let trimmed = line.trim();
        if trimmed.is_empty() {
            continue;
        }
        if let Some(rest) = trimmed.strip_prefix("PAM_") {
            debug!("helper-1 said PAM_{rest}");
            if rest.starts_with("PROMPT_ECHO_OFF") || rest.starts_with("PROMPT_ECHO_ON") {
                warn!(
                    "helper-1 prompted for input we can't supply — \
                     pam_sentinel.so didn't approve. Sending empty reply \
                     so the stack fails out cleanly."
                );
                writer.write_all(b"\n").await.context("reply to helper")?;
                writer.flush().await.context("flush helper reply")?;
            }
        } else if trimmed == "SUCCESS" {
            verdict = Some(true);
            break;
        } else if trimmed == "FAILURE" {
            verdict = Some(false);
            break;
        } else {
            warn!("helper-1 emitted unknown line: {trimmed}");
        }
    }

    Ok(verdict.unwrap_or(false))
}

#[cfg(test)]
mod tests {
    use super::*;
    use tokio::io::{AsyncBufReadExt, AsyncWriteExt};

    #[tokio::test]
    async fn accepts_success_and_rejects_failure_or_eof() {
        for (reply, expected) in [("SUCCESS\n", true), ("FAILURE\n", false), ("", false)] {
            let (mut helper, agent) = tokio::io::duplex(128);
            helper.write_all(reply.as_bytes()).await.unwrap();
            drop(helper);
            let (reader, mut writer) = tokio::io::split(agent);
            assert_eq!(read_verdict(reader, &mut writer).await.unwrap(), expected);
        }
    }

    #[tokio::test]
    async fn responds_to_unexpected_password_prompt_without_a_password() {
        let (helper, agent) = tokio::io::duplex(128);
        let (helper_read, mut helper_write) = tokio::io::split(helper);
        let task = tokio::spawn(async move {
            helper_write
                .write_all(b"PAM_PROMPT_ECHO_OFF Password:\n")
                .await
                .unwrap();
            let mut reader = BufReader::new(helper_read);
            let mut answer = String::new();
            reader.read_line(&mut answer).await.unwrap();
            assert_eq!(answer, "\n");
            helper_write.write_all(b"FAILURE\n").await.unwrap();
        });
        let (reader, mut writer) = tokio::io::split(agent);
        assert!(!read_verdict(reader, &mut writer).await.unwrap());
        task.await.unwrap();
    }
}
