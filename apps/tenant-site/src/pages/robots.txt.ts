// Per-site robots.txt (PRD §8.2). The worker bakes this per business; in the
// template it derives from the build input at build time.
import type { APIRoute } from 'astro';
import { getBusinessData } from '../data/demo.ts';

export const GET: APIRoute = () =>
  new Response(
    `User-agent: *\nAllow: /\nDisallow: /report\n\nSitemap: ${getBusinessData().site_url}/sitemap.xml\n`,
    { headers: { 'content-type': 'text/plain; charset=utf-8' } },
  );
