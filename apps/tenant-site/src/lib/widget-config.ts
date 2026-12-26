/**
 * Builds the widget island bootstrap config (PRD §5.1 rule 3) from canonical
 * BusinessData. Returns null when the tenant has no widget endpoints so the
 * template emits no island script at all.
 */
import type { BusinessData } from '../data/business.ts';
import type { WidgetConfig } from '../widget/types.ts';

export function buildWidgetConfig(business: BusinessData): WidgetConfig | null {
  const widget = business.widget;
  if (!widget) return null;
  const hasCoords = Number.isFinite(business.lat) && Number.isFinite(business.lng);
  const hasLocation = hasCoords || Boolean(business.address?.trim());
  return {
    realtime_contract: widget.realtime_contract,
    site_key: widget.site_key,
    business_id: widget.business_id,
    business_name: business.name,
    api_base: widget.api_base,
    ws_url: widget.ws_url,
    availability: {
      on_duty: business.availability_on ?? true,
      away_message: null,
    },
    status_line: {
      expected_reply_minutes: business.expected_reply_minutes ?? 10,
      source: 'owner_default',
    },
    chat: {
      bubble_delay_ms: 4000,
      lead_capture_after_minutes: 3,
    },
    ...(business.quick_answers?.length ? { quick_answers: business.quick_answers } : {}),
    ...(hasLocation
      ? {
          location: {
            ...(hasCoords ? { lat: business.lat, lng: business.lng } : {}),
            ...(business.address?.trim() ? { address: business.address.trim() } : {}),
          },
        }
      : {}),
    ...(widget.demo ? { demo: true } : {}),
  };
}
