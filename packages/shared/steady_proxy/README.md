# steady_proxy

Steady's transport to its proxy (`jnnabugwu/steady-backend`), shared by every
feature that calls it: the coach (`features/coach/coach_data`) and food
logging. App Attest (the `steady/app_attest` channel and the device-only key
file), StoreKit's signed transaction, the proxy's URL and debug bypass values,
and `SteadyProxyClient`, which signs each request and hands the answer to its
caller. iPhone only. See CLAUDE.md §8 and §11.
