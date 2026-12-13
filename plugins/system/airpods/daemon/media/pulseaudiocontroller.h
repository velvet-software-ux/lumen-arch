#pragma once

#include <QObject>
#include <QString>
#include <atomic>
#include <pulse/pulseaudio.h>

#include "capturematch.hpp"
#include "profilechoice.hpp"

class PulseAudioController : public QObject
{
    Q_OBJECT
    // PulseAudioController owns a pa_threaded_mainloop + pa_context.
    // Both are reference-counted resources that get unref'd in the
    // destructor. Copying would double-free at end of scope and
    // corrupt PulseAudio internals. Q_DISABLE_COPY (the QObject-aware
    // form of =delete on copy ctor + assign) prevents accidental
    // copies — a real concern because the surrounding tray-app code
    // passes this object around by reference + holds it as a raw
    // pointer member, so a value-copy slip would compile silently
    // without the macro.
    Q_DISABLE_COPY(PulseAudioController)

public:
    explicit PulseAudioController(QObject *parent = nullptr);
    ~PulseAudioController();

    bool initialize();
    QString getDefaultSink();
    bool setCardProfile(const QString &cardName, const QString &profileName);
    QString getCardNameForDevice(const QString &macAddress);
    bool isProfileAvailable(const QString &cardName, const QString &profileName);
    QString getActiveCardProfile(const QString &cardName);

    // Live while any stream is attached to this address's mic, which is what a call holds.
    CaptureState captureState(const QString &macAddress);
    // Every profile this card reports, for the pure choice in profilechoice.hpp.
    QVector<ProfileCandidate> getCardProfiles(const QString &cardName);

private:
    pa_threaded_mainloop *m_mainloop = nullptr;
    pa_context *m_context = nullptr;
    bool m_initialized = false;

    static void contextStateCallback(pa_context *c, void *userdata);
    static void sinkInfoCallback(pa_context *c, const pa_sink_info *info, int eol, void *userdata);
    static void cardInfoCallback(pa_context *c, const pa_card_info *info, int eol, void *userdata);
    static void serverInfoCallback(pa_context *c, const pa_server_info *info, void *userdata);

    bool waitForOperation(pa_operation *op);
};
