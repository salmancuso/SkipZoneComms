/*
  ulog.h (SkipZone Comms stand-in)
  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).

  freedv-backend's rade_text.cpp includes "../util/logging/ulog.h" (microlog, MIT) for
  debug prints. We don't need those logs on the iPhone, so this stand-in turns them into
  no-ops. Not a copy of ulog; just the macro names rade_text.cpp uses.
*/
#ifndef SZC_ULOG_STUB_H
#define SZC_ULOG_STUB_H

#define log_trace(...) ((void)0)
#define log_debug(...) ((void)0)
#define log_info(...)  ((void)0)
#define log_warn(...)  ((void)0)
#define log_error(...) ((void)0)
#define log_fatal(...) ((void)0)

#endif /* SZC_ULOG_STUB_H */
