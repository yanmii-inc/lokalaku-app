import type { FeedUpdate } from '../data/business.ts';

export interface FeedGalleryItem {
  src: string;
  kind: 'photo' | 'video';
  caption: string;
  alt: string;
  created_at: string;
}

export function isMediaUpdate(update: FeedUpdate): boolean {
  return update.media_kind === 'photo' || update.media_kind === 'video';
}

/** True when a feed media URL points at a browser-playable video file. */
export function isPlayableVideoSrc(src: string | null | undefined): boolean {
  return Boolean(src && /\.(mp4|webm|mov|m4v)([?#].*)?$/i.test(src));
}

/**
 * Splits the business feed into the two public surfaces:
 * - media: photo/video posts with a usable URL → Gallery
 * - text: text-only posts → Quick Updates
 */
export function splitFeedUpdates(updates: FeedUpdate[]): { media: FeedUpdate[]; text: FeedUpdate[] } {
  const media: FeedUpdate[] = [];
  const text: FeedUpdate[] = [];
  for (const update of updates) {
    if (isMediaUpdate(update)) {
      if (update.media_url) media.push(update);
    } else {
      text.push(update);
    }
  }
  return { media, text };
}

export function buildFeedGallery(updates: FeedUpdate[], businessName: string): FeedGalleryItem[] {
  return splitFeedUpdates(updates).media.map((update, index) => {
    const src = update.media_url as string;
    return {
      src,
      kind: update.media_kind === 'video' && isPlayableVideoSrc(src) ? 'video' : 'photo',
      caption: update.body,
      alt: update.body || `${businessName} gallery item ${index + 1}`,
      created_at: update.created_at,
    };
  });
}
