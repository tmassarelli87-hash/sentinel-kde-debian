# CMake generated Testfile for 
# Source directory: /home/tom/sentinel-kde-debian/kcm
# Build directory: /home/tom/sentinel-kde-debian/kcm/kcm-build
# 
# This file includes the relevant testing commands required for 
# testing this directory and lists subdirectories to be tested as well.
add_test([=[appstreamtest]=] "/usr/bin/cmake" "-DAPPSTREAMCLI=/usr/bin/appstreamcli" "-DINSTALL_FILES=/home/tom/sentinel-kde-debian/kcm/kcm-build/install_manifest.txt" "-P" "/usr/share/ECM/kde-modules/appstreamtest.cmake")
set_tests_properties([=[appstreamtest]=] PROPERTIES  _BACKTRACE_TRIPLES "/usr/share/ECM/kde-modules/KDECMakeSettings.cmake;168;add_test;/usr/share/ECM/kde-modules/KDECMakeSettings.cmake;187;appstreamtest;/usr/share/ECM/kde-modules/KDECMakeSettings.cmake;0;;/home/tom/sentinel-kde-debian/kcm/CMakeLists.txt;7;include;/home/tom/sentinel-kde-debian/kcm/CMakeLists.txt;0;")
