# 04  UI and interaction

## Identity

Mithravo is the working name. A small custom M and a Hyderabad lake and bridge skyline anchor the search in its city. The scene is drawn locally, separate from portfolio evidence. A dark teal masthead frames a short question or title. Warm paper and ink carry the form. Rust highlights the sun and selected details. Keep actions in teal. Use a single continuous form with rules between decisions.

| Token | Application |
| --- | --- |
| Deep teal #103C3C, action #00665B | Masthead, active controls and primary action. White foreground. |
| Paper #FFFCF6, surface #FFFFFF | Page and editor backgrounds. |
| Ink #152F30, muted #486261 | Headings, values and secondary explanations. |
| Brick #A13F25, gold #FFBB70 | Secondary emphasis and illustration. Gold stays off light text. |
| Success #176747, warning #885000, error #AC3038 | Always pair with a message or symbol. |
| Type | Native sans. 32 title, 22 section, 18 selected value, 16 body, 14 supporting. Use weight before size. |
| Space | 4, 8, 12, 16, 20, 24, 32 and 40 logical pixels. At least 48 for touch. |
| Shape | 12 for inputs and buttons, 24 for sheet edges. Default to flat surfaces. |

## Behaviour

Use outlined Material icons with visible text or tooltips. Label every editable field, keep errors next to input and make progress understandable to screen readers. Use a filled primary button, text for secondary actions, chips for single choices and a slider plus steppers for exact distance. Use adaptive dialogs for dates or destructive confirmation. Use a scrollable, keyboard-aware bottom sheet for focused edits. Show quiet skeletons during search, explicit retry on connection errors and filter reset on zero matches.

Keep the guest flow linear. A switch at the top changes between booking a session and offering services. Booking has Explore, Bookings and Account. Offering has Jobs, Availability, Earnings and Account. List what needs an answer first. When signed out, Bookings explains itself and offers sign-in. Messages look like a chat with the field always in view. Each booking opens with its status and one sentence on what happens next. Preserve focus order, platform back gestures, safe insets, scrolling, reduced motion and system font scaling. Use selection haptics sparingly. Check narrow portrait, landscape, tablet and 200% text. Verify contrast, touch size, spoken labels and that no meaning depends on colour alone.

Offer taps before typing: use chips for common amounts and keep unusual saved values available. Selected chips are solid teal and never change width. Multi-step forms show progress, keep the main action above the keyboard and offer Save and exit. An action that cannot finish yet explains why instead of being disabled. Fade content for about 220 ms with `Smooth`, use `Pulse` placeholders while loading, and remove both under reduced motion.

## Explore interactions

Use a single date row to open the calendar and a clear button to return to any date. Edit distance and optional budget together. Apply saves both values and dismissing the sheet discards both edits. Reset keeps the destination. Keep search above the tabs on regular phones and inside the scroll view for short displays or enlarged type.

The skyline rises once over 850 ms. Switching tabs and selecting a style use 220 ms transitions. Narrow screens use wrapping style chips. Reduced motion skips these transitions. Review the [default](screens/discovery.png) and [selected](screens/discovery-selected.png) states together.

## Layout review

The first screen identifies the service and city, then location, date, radius, total budget, style and one action. Location selection explains manual and optional device entry. Photographers appear with initials until approved photos exist. Results show the chosen area, all-in price, approximate distance and terms. No fake inventory, ratings or badges. Later profile pages lead with consented work and a named provider, then exclusions, edits and delivery time above the request action.

### Session calendar

Tap the date row to open the [animated calendar](screens/calendar.gif). Swipe horizontally or use the arrows to browse months. Tap a day to preview it, then confirm the date shown on the button. Closing or dragging the sheet down discards the edit. The sheet uses a 380 ms entrance, a 330 ms month change and a 260 ms selection animation. Reduce Motion removes the timed transitions. The date is interpreted in India and the server still checks each start against the 24-hour lead time.

The [calendar preview](screens/calendar.png) uses sample dates. Weeks start on Monday. Grey numbers outside the month are context only. A pale yellow square follows the selected day. A thin outline and dot mark the next reported opening for each matching package on the first results page. Coral indicates couple portraits, blue indicates solo and gold means both appear that day. The text below the calendar and screen reader labels identify the style. Dates without markers remain searchable. Opening the sheet makes one search with the current filters except the date. Changing months makes no additional requests.

### Portrait results and session details

In [results](screens/portrait-sessions.png) the total sits beside the name and the next opening follows the package summary. Once all matches load, a single menu sorts multiple sessions by distance, price or next opening. The entire row opens [session details](screens/details.png). Details refresh the terms and group available times by date in India. Show the selected date first, or the first two days for an unrestricted search. If the selected day has filled up, explain the change. Expand other dates on demand. Inclusions, delivery, exclusions and provider background follow the schedule. At narrow widths or large text sizes the thumbnail moves above the text.

Only labelled local fixtures show [sample imagery](../assets/sample_portraits/CREDITS.md). A shared photo transition connects the listing, cover and [zoomable viewer](screens/sample-photo.png). Reduce Motion skips this transition. Connected listings retain a text-first layout until the portfolio approval process is available.
