// SPDX-License-Identifier: GPL-3.0-or-later
#include <KQuickConfigModule>
#include <KPluginFactory>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>

class SentinelModule : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap values READ values NOTIFY valuesChanged)
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
public:
    SentinelModule(QObject *parent, const KPluginMetaData &data)
        : KQuickConfigModule(parent, data)
    {
        setButtons({});
        reload();
    }

    QVariantMap values() const { return m_values; }
    QString status() const { return m_status; }
    bool busy() const { return m_busy; }

    Q_INVOKABLE void setValue(const QString &key, const QVariant &value)
    {
        if (m_values.contains(key) && m_values.value(key) != value) {
            m_values.insert(key, value);
            emit valuesChanged();
        }
    }

    Q_INVOKABLE void reload()
    {
        run(false);
    }

    Q_INVOKABLE void applySettings()
    {
        run(true);
    }

Q_SIGNALS:
    void valuesChanged();
    void statusChanged();
    void busyChanged();

private:
    void run(bool write)
    {
        if (m_busy)
            return;
        m_busy = true;
        emit busyChanged();
        m_status.clear();
        emit statusChanged();
        auto *process = new QProcess(this);
        connect(process, &QProcess::errorOccurred, this, [this, process](QProcess::ProcessError error) {
            if (error == QProcess::FailedToStart) {
                m_status = process->errorString();
                m_busy = false;
                emit statusChanged();
                emit busyChanged();
                process->deleteLater();
            }
        });
        connect(process, &QProcess::finished, this, [this, process, write](int exitCode, QProcess::ExitStatus exitStatus) {
            const auto output = process->readAllStandardOutput();
            const auto error = process->readAllStandardError().trimmed();
            if (exitStatus != QProcess::NormalExit || exitCode != 0) {
                m_status = error.isEmpty() ? QStringLiteral("Operazione non riuscita o autorizzazione annullata.") : QString::fromUtf8(error);
            } else if (write) {
                m_status = QStringLiteral("Impostazioni salvate.");
            } else {
                QJsonParseError parseError;
                const auto doc = QJsonDocument::fromJson(output, &parseError);
                if (parseError.error != QJsonParseError::NoError || !doc.isObject()) {
                    m_status = QStringLiteral("Risposta di configurazione non valida: ") + parseError.errorString();
                } else {
                    m_values = doc.object().toVariantMap();
                    emit valuesChanged();
                }
            }
            m_busy = false;
            emit statusChanged();
            emit busyChanged();
            process->deleteLater();
        });
        const QString helper = QStringLiteral("/usr/lib/sentinel-kde/sentinel-config");
        if (write) {
            process->start(QStringLiteral("/usr/bin/pkexec"), {helper, QStringLiteral("write")});
            process->write(QJsonDocument(QJsonObject::fromVariantMap(m_values)).toJson(QJsonDocument::Compact));
            process->closeWriteChannel();
        } else {
            process->start(helper, {QStringLiteral("read")});
        }
    }

    QVariantMap m_values;
    QString m_status;
    bool m_busy = false;
};

K_PLUGIN_CLASS_WITH_JSON(SentinelModule, "kcm_sentinel.json")
#include "sentinel.moc"
