# 03  System architecture

## Follow one search

1. The app root creates the location and search adapters. Screens receive interfaces through constructors. Widget tests can replace either boundary without global setup.
2. A form holds a destination, radius, optional date, budget and portrait preferences. Editors return values through the Navigator. Back discards an unfinished edit. Screens own short-lived state and dispose controllers.
3. The location adapter maps one foreground fix to a proposed area on the device. The visitor chooses where to look. No coordinate trail is necessary.
4. A typed query crosses the network to a public Firebase HTTPS function. It validates input and reads private inventory. Only safe fields on eligible offers return. The server owns category activation, checks, travel and price. The results route handles progress, errors, empty results and retry separately.
5. Opening a result calls offerDetails with the category, locality and package ID. The server repeats the eligibility checks and returns all upcoming starts. The tapped summary stays on screen while this loads, then the fresh terms replace it. A withdrawn package answers 410 and leaves the results list. A 404 means the endpoint itself is missing.
6. Booking will use authenticated server commands and immutable accepted terms. FCM alerts point back to authoritative state. They cannot transition a job.

## Where code belongs

| Path | Responsibility |
| --- | --- |
| lib/main.dart and lib/app | Start the app, bind environment, theme, dependencies and routes. |
| lib/core | Reusable appearance and interaction patterns. No marketplace permissions. |
| lib/features/location | Pilot locality data, matching and permission boundary. |
| lib/features/discovery | Search values, data adapter, form, editors and results. |
| lib/features/account | Account values, Firebase Auth and Google adapters, sign-in and account page. |
| lib/features/provider | Photographer application, its server adapter, view model and form steps. |
| functions | Server validation, private reads and public projection. |
| test and integration_test | Logic and rendering tests, then device journeys. |

A domain object describes a valid choice, an adapter translates an outside API and a widget presents the result. Add a shared controller when several screens must observe the same mutable state. Navigator handles a short route stack and platform back behaviour. Introduce URL routing for provider links when their domain and attribution policy are confirmed.

## Evolution

One account can act as buyer and provider. Keep category data, checks and booking model separate from the account. The first implementation supports scheduled offerings only. A listing references a named performer, a category and versioned terms. Add category-specific fields behind activation checks. The client must also support that workflow before the server enables it. Existing bookings retain their snapshot.

Use per-destination service areas in the pilot. A locality is the search origin. Approximate travel distance is computed or reviewed server-side against that origin, never supplied by a buyer. For larger regions benchmark geohash range reads over coarse service points, deduplicate and recheck distance, or precompute locality inventory. Do not expose a residential pin.

## Views and view models

Screens that load or change data use MVVM. `domain` and `data` are the model. A view model in `presentation/view_models` holds the state and actions, calls an injected interface and extends the small `ViewModel` class over Flutter's ChangeNotifier. A view in `presentation/views` listens with ListenableBuilder, draws the state and owns only widgets, text controllers and navigation. View models never import widgets, so unit tests can drive them directly. A short form that only returns a choice may keep local state.

The first local flow deliberately has no generic event bus, database mirror or state-management package. If a later feature needs observation across routes, introduce a scoped controller behind the same typed boundaries.
