import { describe, expect, it } from 'vitest';
import { buildFeedGallery, splitFeedUpdates } from '../src/lib/feed.ts';
import type { FeedUpdate } from '../src/data/business.ts';

const update = (overrides: Partial<FeedUpdate>): FeedUpdate => ({
  id: 'post',
  author_name: 'Owner',
  author_handle: 'owner',
  body: 'post body',
  created_at: '2026-12-20T00:00:00Z',
  media_kind: 'none',
  ...overrides,
});

describe('feed split for gallery and quick updates', () => {
  it('routes photo/video posts with media to the gallery and text-only posts to Quick Updates', () => {
    const updates = [
      update({ id: 'text-1', body: 'text one' }),
      update({ id: 'photo-1', body: 'photo one', media_kind: 'photo', media_url: 'https://cdn.example/photo.jpg' }),
      update({ id: 'video-1', body: 'video one', media_kind: 'video', media_url: 'https://cdn.example/video.mp4' }),
      update({ id: 'text-2', body: 'text two' }),
    ];

    const { media, text } = splitFeedUpdates(updates);
    expect(media.map((u) => u.id)).toEqual(['photo-1', 'video-1']);
    expect(text.map((u) => u.id)).toEqual(['text-1', 'text-2']);

    const gallery = buildFeedGallery(updates, 'Kopi Senja');
    expect(gallery.map((g) => [g.kind, g.src, g.caption])).toEqual([
      ['photo', 'https://cdn.example/photo.jpg', 'photo one'],
      ['video', 'https://cdn.example/video.mp4', 'video one'],
    ]);
  });

  it('treats a video post with a non-playable media URL as a photo tile', () => {
    const updates = [
      update({ id: 'video-img', body: 'video still', media_kind: 'video', media_url: 'https://cdn.example/still' }),
      update({ id: 'video-mp4', body: 'clip', media_kind: 'video', media_url: 'https://cdn.example/clip.mp4?sig=1' }),
    ];
    expect(buildFeedGallery(updates, 'Kopi Senja').map((g) => [g.kind, g.src])).toEqual([
      ['photo', 'https://cdn.example/still'],
      ['video', 'https://cdn.example/clip.mp4?sig=1'],
    ]);
  });

  it('drops media posts without a media URL and treats missing media_kind as text', () => {
    const updates = [
      update({ id: 'photo-missing', media_kind: 'photo', media_url: null }),
      update({ id: 'legacy-text', media_kind: undefined, media_url: undefined }),
    ];

    const { media, text } = splitFeedUpdates(updates);
    expect(media).toHaveLength(0);
    expect(text.map((u) => u.id)).toEqual(['legacy-text']);
  });
});
