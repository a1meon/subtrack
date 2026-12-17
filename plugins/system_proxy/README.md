# system_proxy

Lightweight Darwin-only Flutter plugin (iOS 17+ / macOS 14+) that reads system
proxy settings via `CFNetworkCopySystemProxySettings` and resolves per-URL
proxies via `CFNetworkCopyProxiesForURL`.

Non-Darwin platforms safely return `null` / empty lists without throwing.
