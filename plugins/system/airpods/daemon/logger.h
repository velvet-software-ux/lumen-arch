#pragma once

#include <QDebug>
#include <QLoggingCategory>
#include <unistd.h>

Q_DECLARE_LOGGING_CATEGORY(lumenAirpods)

// ANSI color helpers. The escape sequences make terminal output readable
// but appear as literal `\033[32m` garbage when stderr is redirected
// (journald, `2>&1 | tee`, systemd-managed service). Gate on
// isatty(STDERR_FILENO); cached once at first use.
namespace lumen_airpods_log_detail {
inline bool ttyOnce()
{
    static const bool t = ::isatty(STDERR_FILENO);
    return t;
}
inline const char *clr(const char *code) { return ttyOnce() ? code : ""; }
} // namespace lumen_airpods_log_detail

#define LOG_INFO(msg)  qCInfo(lumenAirpods)     << lumen_airpods_log_detail::clr("\033[32m") << msg << lumen_airpods_log_detail::clr("\033[0m")
#define LOG_WARN(msg)  qCWarning(lumenAirpods)  << lumen_airpods_log_detail::clr("\033[33m") << msg << lumen_airpods_log_detail::clr("\033[0m")
#define LOG_ERROR(msg) qCCritical(lumenAirpods) << lumen_airpods_log_detail::clr("\033[31m") << msg << lumen_airpods_log_detail::clr("\033[0m")
#define LOG_DEBUG(msg) qCDebug(lumenAirpods)    << lumen_airpods_log_detail::clr("\033[34m") << msg << lumen_airpods_log_detail::clr("\033[0m")
