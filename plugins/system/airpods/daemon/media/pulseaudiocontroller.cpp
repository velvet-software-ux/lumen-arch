#include "pulseaudiocontroller.h"
#include "capturematch.hpp"
#include "profilechoice.hpp"
#include "logger.h"
#include <QElapsedTimer>
#include <QThread>

PulseAudioController::PulseAudioController(QObject *parent)
    : QObject(parent)
{
}

PulseAudioController::~PulseAudioController()
{
    // Order matters: stop the threaded mainloop *first* so no callback can
    // run while we tear down the context underneath it.
    if (m_mainloop) {
        pa_threaded_mainloop_stop(m_mainloop);
    }
    if (m_context) {
        pa_context_set_state_callback(m_context, nullptr, nullptr);
        pa_context_disconnect(m_context);
        pa_context_unref(m_context);
        m_context = nullptr;
    }
    if (m_mainloop) {
        pa_threaded_mainloop_free(m_mainloop);
        m_mainloop = nullptr;
    }
    m_initialized = false;
}

bool PulseAudioController::initialize()
{
    m_mainloop = pa_threaded_mainloop_new();
    if (!m_mainloop)
    {
        LOG_ERROR("Failed to create PulseAudio mainloop");
        return false;
    }

    pa_mainloop_api *api = pa_threaded_mainloop_get_api(m_mainloop);
    m_context = pa_context_new(api, "AirPods");
    if (!m_context)
    {
        LOG_ERROR("Failed to create PulseAudio context");
        return false;
    }

    pa_context_set_state_callback(m_context, contextStateCallback, this);
    
    if (pa_threaded_mainloop_start(m_mainloop) < 0)
    {
        LOG_ERROR("Failed to start PulseAudio mainloop");
        return false;
    }

    pa_threaded_mainloop_lock(m_mainloop);
    
    if (pa_context_connect(m_context, nullptr, PA_CONTEXT_NOFLAGS, nullptr) < 0)
    {
        LOG_ERROR("Failed to connect to PulseAudio");
        pa_threaded_mainloop_unlock(m_mainloop);
        return false;
    }

    // Wait for context to be ready, with a hard cap so a broken daemon
    // can't freeze startup. pa_threaded_mainloop_wait drops the lock and
    // wakes on the next signal; cap to ~5s by counting iterations.
    QElapsedTimer timer; timer.start();
    constexpr qint64 kInitTimeoutMs = 5000;
    while (pa_context_get_state(m_context) != PA_CONTEXT_READY)
    {
        if (!PA_CONTEXT_IS_GOOD(pa_context_get_state(m_context)))
        {
            LOG_ERROR("PulseAudio context failed");
            pa_threaded_mainloop_unlock(m_mainloop);
            return false;
        }
        if (timer.elapsed() > kInitTimeoutMs) {
            LOG_ERROR("PulseAudio context did not become ready in 5s");
            pa_threaded_mainloop_unlock(m_mainloop);
            return false;
        }
        pa_threaded_mainloop_wait(m_mainloop);
    }

    pa_threaded_mainloop_unlock(m_mainloop);
    m_initialized = true;
    LOG_INFO("PulseAudio controller initialized");
    return true;
}

void PulseAudioController::contextStateCallback(pa_context *c, void *userdata)
{
    PulseAudioController *controller = static_cast<PulseAudioController*>(userdata);
    if (!controller || !controller->m_mainloop) return;
    const pa_context_state_t st = pa_context_get_state(c);
    if (st == PA_CONTEXT_FAILED || st == PA_CONTEXT_TERMINATED) {
        LOG_WARN("PulseAudio context state changed to " << static_cast<int>(st));
    }
    pa_threaded_mainloop_signal(controller->m_mainloop, 0);
}

QString PulseAudioController::getDefaultSink()
{
    if (!m_initialized) return QString();

    struct CallbackData {
        QString sinkName;
        pa_threaded_mainloop *mainloop = nullptr;
    } data;
    data.mainloop = m_mainloop;

    auto callback = [](pa_context *c, const pa_server_info *info, void *userdata) {
        CallbackData *d = static_cast<CallbackData*>(userdata);
        if (info && info->default_sink_name)
        {
            d->sinkName = QString::fromUtf8(info->default_sink_name);
        }
        pa_threaded_mainloop_signal(d->mainloop, 0);
    };

    pa_threaded_mainloop_lock(m_mainloop);
    pa_operation *op = pa_context_get_server_info(m_context, callback, &data);
    if (op)
    {
        waitForOperation(op);
        pa_operation_unref(op);
    }
    pa_threaded_mainloop_unlock(m_mainloop);

    return data.sinkName;
}

bool PulseAudioController::setCardProfile(const QString &cardName, const QString &profileName)
{
    if (!m_initialized) return false;

    pa_threaded_mainloop_lock(m_mainloop);
    
    auto successCallback = [](pa_context *c, int success, void *userdata) {
        pa_threaded_mainloop *mainloop = static_cast<pa_threaded_mainloop*>(userdata);
        pa_threaded_mainloop_signal(mainloop, 0);
    };
    
    pa_operation *op = pa_context_set_card_profile_by_name(m_context, 
        cardName.toUtf8().constData(), 
        profileName.toUtf8().constData(), 
        successCallback, m_mainloop);
    bool success = waitForOperation(op);
    if (op) pa_operation_unref(op);
    pa_threaded_mainloop_unlock(m_mainloop);

    return success;
}

QString PulseAudioController::getCardNameForDevice(const QString &macAddress)
{
    if (!m_initialized) return QString();

    struct CallbackData {
        QString cardName;
        QString targetMac;
        pa_threaded_mainloop *mainloop = nullptr;
    } data;
    data.targetMac = macAddress;
    data.mainloop = m_mainloop;

    auto callback = [](pa_context *c, const pa_card_info *info, int eol, void *userdata) {
        CallbackData *d = static_cast<CallbackData*>(userdata);
        // PulseAudio reports a failed query with a negative eol, which must wake the waiter too.
        if (eol != 0)
        {
            pa_threaded_mainloop_signal(d->mainloop, 0);
            return;
        }
        if (info)
        {
            QString name = QString::fromUtf8(info->name);
            if (name.startsWith("bluez") && name.contains(d->targetMac))
            {
                d->cardName = name;
                pa_threaded_mainloop_signal(d->mainloop, 0);
            }
        }
    };

    pa_threaded_mainloop_lock(m_mainloop);
    pa_operation *op = pa_context_get_card_info_list(m_context, callback, &data);
    if (op)
    {
        waitForOperation(op);
        pa_operation_unref(op);
    }
    pa_threaded_mainloop_unlock(m_mainloop);

    return data.cardName;
}

bool PulseAudioController::isProfileAvailable(const QString &cardName, const QString &profileName)
{
    if (!m_initialized) return false;

    struct CallbackData {
        bool available = false;
        QString targetCard;
        QString targetProfile;
        pa_threaded_mainloop *mainloop = nullptr;
    } data;
    data.targetCard = cardName;
    data.targetProfile = profileName;
    data.mainloop = m_mainloop;

    auto callback = [](pa_context *c, const pa_card_info *info, int eol, void *userdata) {
        CallbackData *d = static_cast<CallbackData*>(userdata);
        // PulseAudio reports a failed query with a negative eol, which must wake the waiter too.
        if (eol != 0)
        {
            pa_threaded_mainloop_signal(d->mainloop, 0);
            return;
        }
        if (info && QString::fromUtf8(info->name) == d->targetCard)
        {
            for (uint32_t i = 0; i < info->n_profiles; i++)
            {
                if (QString::fromUtf8(info->profiles[i].name) == d->targetProfile)
                {
                    d->available = true;
                    break;
                }
            }
            pa_threaded_mainloop_signal(d->mainloop, 0);
        }
    };

    pa_threaded_mainloop_lock(m_mainloop);
    pa_operation *op = pa_context_get_card_info_by_name(m_context, cardName.toUtf8().constData(), callback, &data);
    if (op)
    {
        waitForOperation(op);
        pa_operation_unref(op);
    }
    pa_threaded_mainloop_unlock(m_mainloop);

    return data.available;
}

// A stream attached to the AirPods mic is a call holding the headset profile, and a
// muted caller still holds it, so both queries run under one lock to see one server state.
CaptureState PulseAudioController::captureState(const QString &macAddress)
{
    // Both are known here rather than unanswered, and the activation path already handles them.
    if (!m_initialized || macAddress.isEmpty()) return CaptureState::Idle;

    struct SourceData {
        QVector<uint32_t> indexes;
        bool failed = false;
        QString macAddress;
        pa_threaded_mainloop *mainloop = nullptr;
    } sources;
    sources.macAddress = macAddress;
    sources.mainloop = m_mainloop;

    auto sourceCallback = [](pa_context *, const pa_source_info *info, int eol, void *userdata) {
        SourceData *d = static_cast<SourceData*>(userdata);
        if (eol != 0) {
            if (eol < 0) d->failed = true;
            pa_threaded_mainloop_signal(d->mainloop, 0);
            return;
        }
        // The card's own monitor carries the same address and runs under music, so it is excluded.
        if (!info || info->monitor_of_sink != PA_INVALID_INDEX) {
            return;
        }
        if (sourceNamesAddress(QString::fromUtf8(info->name), d->macAddress)) {
            d->indexes.append(info->index);
        }
    };

    struct StreamData {
        bool capturing = false;
        bool failed = false;
        QVector<uint32_t> indexes;
        pa_threaded_mainloop *mainloop = nullptr;
    } streams;
    streams.mainloop = m_mainloop;

    auto streamCallback = [](pa_context *, const pa_source_output_info *info, int eol, void *userdata) {
        StreamData *d = static_cast<StreamData*>(userdata);
        if (eol != 0) {
            if (eol < 0) d->failed = true;
            pa_threaded_mainloop_signal(d->mainloop, 0);
            return;
        }
        // A corked stream is an app holding the mic open without capturing, which must not pin the card.
        if (info && !info->corked && d->indexes.contains(info->source)) {
            d->capturing = true;
        }
    };

    pa_threaded_mainloop_lock(m_mainloop);
    pa_operation *sourceOp = pa_context_get_source_info_list(m_context, sourceCallback, &sources);
    const bool sourcesWaited = sourceOp != nullptr && waitForOperation(sourceOp);
    if (sourceOp) {
        pa_operation_unref(sourceOp);
    }
    bool streamsWaited = true;
    if (sourcesWaited && !sources.failed && !sources.indexes.isEmpty()) {
        streams.indexes = sources.indexes;
        pa_operation *streamOp = pa_context_get_source_output_info_list(m_context, streamCallback, &streams);
        streamsWaited = streamOp != nullptr && waitForOperation(streamOp);
        if (streamOp) {
            pa_operation_unref(streamOp);
        }
    }
    pa_threaded_mainloop_unlock(m_mainloop);

    if (!sourcesWaited || sources.failed || !streamsWaited || streams.failed) {
        LOG_WARN("PulseAudio capture query failed for " << macAddress << ", capture state unknown");
        return CaptureState::Unknown;
    }
    return streams.capturing ? CaptureState::Live : CaptureState::Idle;
}

QVector<ProfileCandidate> PulseAudioController::getCardProfiles(const QString &cardName)
{
    if (!m_initialized || cardName.isEmpty()) {
        LOG_WARN("No card to query for profiles, name=" << cardName << " initialized=" << m_initialized);
        return {};
    }

    struct CallbackData {
        QVector<ProfileCandidate> candidates;
        bool failed = false;
        QString targetCard;
        pa_threaded_mainloop *mainloop = nullptr;
    } data;
    data.targetCard = cardName;
    data.mainloop = m_mainloop;

    auto callback = [](pa_context *, const pa_card_info *info, int eol, void *userdata) {
        CallbackData *d = static_cast<CallbackData*>(userdata);
        // PulseAudio completes the operation even on an error, so record the negative eol.
        if (eol != 0) {
            if (eol < 0) d->failed = true;
            pa_threaded_mainloop_signal(d->mainloop, 0);
            return;
        }
        if (!info || QString::fromUtf8(info->name) != d->targetCard || !info->profiles2) {
            return;
        }
        // profiles2 is a null-terminated array of pointers, unlike the flat profiles list.
        for (pa_card_profile_info2 **p = info->profiles2; *p; ++p) {
            d->candidates.append(ProfileCandidate{
                QString::fromUtf8((*p)->name),
                QString::fromUtf8((*p)->description ? (*p)->description : ""),
                static_cast<int>((*p)->priority),
                (*p)->available != 0,
                (*p)->n_sinks,
                (*p)->n_sources,
            });
        }
        pa_threaded_mainloop_signal(d->mainloop, 0);
    };

    pa_threaded_mainloop_lock(m_mainloop);
    pa_operation *op = pa_context_get_card_info_by_name(
        m_context, cardName.toUtf8().constData(), callback, &data);
    const bool queried = op != nullptr && waitForOperation(op);
    if (op) {
        pa_operation_unref(op);
    }
    pa_threaded_mainloop_unlock(m_mainloop);

    if (!queried || data.failed) {
        LOG_WARN("PulseAudio card query failed for " << cardName << ", profile list is empty");
    }
    return data.candidates;
}

QString PulseAudioController::getActiveCardProfile(const QString &cardName)
{
    if (!m_initialized) return QString();

    struct CallbackData {
        QString activeProfile;
        QString targetCard;
        pa_threaded_mainloop *mainloop = nullptr;
    } data;
    data.targetCard = cardName;
    data.mainloop = m_mainloop;

    auto callback = [](pa_context *, const pa_card_info *info, int eol, void *userdata) {
        CallbackData *d = static_cast<CallbackData*>(userdata);
        // PulseAudio reports a failed query with a negative eol, which must wake the waiter too.
        if (eol != 0) {
            pa_threaded_mainloop_signal(d->mainloop, 0);
            return;
        }
        if (info && QString::fromUtf8(info->name) == d->targetCard && info->active_profile2) {
            d->activeProfile = QString::fromUtf8(info->active_profile2->name);
            pa_threaded_mainloop_signal(d->mainloop, 0);
        }
    };

    pa_threaded_mainloop_lock(m_mainloop);
    pa_operation *op = pa_context_get_card_info_by_name(
        m_context, cardName.toUtf8().constData(), callback, &data);
    if (op) {
        waitForOperation(op);
        pa_operation_unref(op);
    }
    pa_threaded_mainloop_unlock(m_mainloop);
    return data.activeProfile;
}

bool PulseAudioController::waitForOperation(pa_operation *op)
{
    if (!op) return false;

    QElapsedTimer timer; timer.start();
    constexpr qint64 kOpTimeoutMs = 3000;
    while (pa_operation_get_state(op) == PA_OPERATION_RUNNING)
    {
        if (timer.elapsed() > kOpTimeoutMs) {
            LOG_WARN("PulseAudio operation timed out after 3s");
            pa_operation_cancel(op);
            return false;
        }
        pa_threaded_mainloop_wait(m_mainloop);
    }

    return pa_operation_get_state(op) == PA_OPERATION_DONE;
}
