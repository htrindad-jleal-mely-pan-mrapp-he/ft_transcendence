---
paths:
  - "frontend/**"
---

# Frontend rules (Angular)

- This is **Angular** (current TypeScript framework), **not AngularJS**. Never use `angular.module`, `$scope`, controllers or other 1.x patterns.
- Standalone components only (no NgModules). Use the current CLI conventions from `ng generate`.
- UI state lives in **signals**. The app is zoneless with OnPush by default, so state changed outside signals won't re-render.
- The socket connection lives in one `core/` service (`socket.io-client`). Expose events as RxJS observables; components read signals derived from them.
- Server-authoritative: the client sends intentions and renders what the server says. Never compute pots, winners or legality as the source of truth on the client (client-side hints like disabling an illegal button are fine).
- Every form validates on the client (the server validates again).
- **Zero warnings or errors in the Chrome console**: a rejection criterion. Check the console after every UI change.
- Responsive and accessible: semantic elements, labels on inputs, keyboard-usable controls.
- Privacy Policy and Terms of Service live in `features/legal/`, linked from the footer, with real content (play money only, what data is stored). Missing or placeholder pages = project rejected.
- Before changing Angular or Node versions, check https://angular.dev/reference/versions.
