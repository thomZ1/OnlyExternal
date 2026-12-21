# Sourced from the repository root by build.sh and check.sh.
compile_oe() {
    xcrun clang -O2 -fobjc-arc -Wall -Werror -mmacosx-version-min=13.0 -arch arm64 \
        -framework Cocoa -framework Carbon -framework ServiceManagement -framework IOKit \
        Sources/{AppController,DisplayController,Preferences,Displays,Watchdog}.m "$@"
}
