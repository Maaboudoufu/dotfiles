# Offline fallback

Search the web with `searxng` first. If it fails (timeout, connection error, no network), use the `kiwix` tools instead: they read offline ZIM archives (Wikipedia, Stack Overflow, docs) in `~/zim`. Tell the user the answer came from offline archives, which may be out of date.

If a `kiwix` call returns an error (for example "ZIM File Not Found" or no archives loaded), do not retry it. Stop and tell the user the offline archives are unavailable. Never invent or guess a `zim_file_path`; only use paths that a kiwix tool listed.
