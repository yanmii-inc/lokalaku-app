/**
 * Builds Schema.org JSON-LD from available tenant data without assuming every
 * tenant is a commercial LocalBusiness or has a physical address/phone.
 */
import type { BusinessData } from '../data/business.ts';

const DAY_NAMES = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

export function hasValidCoords(lat?: number | null, lng?: number | null): boolean {
  return typeof lat === 'number' && Number.isFinite(lat) && typeof lng === 'number' && Number.isFinite(lng);
}

export function buildJsonLd(business: BusinessData): Record<string, unknown> {
  const address = business.address?.trim();
  const phone = business.contact?.tel_number?.trim();
  const coordsOk = hasValidCoords(business.lat, business.lng);
  const hours = Array.isArray(business.hours) ? business.hours : [];
  const hero = business.photos?.find((p) => p.is_hero) ?? business.photos?.[0];
  const description = business.seo?.meta_description?.trim() || business.description?.trim();

  // Use LocalBusiness when physical presence or operating hours exist;
  // fall back to Organization for non-physical/general entities.
  const entityType = address || coordsOk || hours.length > 0 ? 'LocalBusiness' : 'Organization';

  return {
    '@context': 'https://schema.org',
    '@type': entityType,
    name: business.name,
    ...(description ? { description } : {}),
    ...(address
      ? {
          address: {
            '@type': 'PostalAddress',
            streetAddress: address,
          },
        }
      : {}),
    ...(phone ? { telephone: phone } : {}),
    ...(coordsOk ? { geo: { '@type': 'GeoCoordinates', latitude: business.lat, longitude: business.lng } } : {}),
    ...(hero?.src ? { image: `${business.site_url}${hero.src}` } : {}),
    ...(hours.length > 0
      ? {
          openingHoursSpecification: hours.map((h) => ({
            '@type': 'OpeningHoursSpecification',
            dayOfWeek: DAY_NAMES[h.day],
            opens: h.open,
            closes: h.close,
          })),
        }
      : {}),
    url: business.site_url,
  };
}
