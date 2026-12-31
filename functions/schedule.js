'use strict';

const minute = 60000, hour = 60 * minute, day = 24 * hour, ist = 330 * minute;

function deadline(now) {
  const midnight = Math.floor((now + ist) / day) * day - ist;
  const end = midnight + 18 * hour;
  const start = Math.max(now, midnight + 9 * hour);
  const remaining = 2 * hour - Math.max(0, end - start);
  return remaining <= 0 ? start + 2 * hour : midnight + day + 9 * hour + remaining;
}

function available(profile, offer, start, replacing, now) {
  const buffer = (profile.bufferMinutes ?? 30) * minute;
  const end = start + offer.durationMinutes * minute;
  return (profile.reservations ?? []).every(slot =>
    (replacing && slot.id === replacing) ||
    // An accepted time that was never paid for is free again.
    (slot.until && slot.until <= now) ||
    end + buffer <= slot.start || start >= slot.end + buffer);
}

function daylight(start, duration) {
  const time = (start + ist) % day;
  return time >= 6 * hour && time + duration * minute <= 18 * hour;
}

module.exports = { minute, hour, day, deadline, available, daylight };
