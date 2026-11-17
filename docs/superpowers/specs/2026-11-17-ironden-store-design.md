# IronDen – Home-Fitness-Shop (Design)

## Intent
IronDen is an international (English) online store for home-fitness equipment,
sold via dropshipping. The owner wants a store that makes money and that makes
buyers feel "in good hands". Trust is the main lever: dropshipping stores often
look cheap and untrustworthy, so a focused, well-built brand store is the edge.

## Goals
- Turn the existing Vercel `nextjs-commerce` template into the IronDen brand store.
- Energetic & sporty look: dark background, one strong accent colour, bold type.
- Strong product pages (for visitors arriving from TikTok/Instagram on a single
  product) plus a clear homepage and collections (for browsers).
- Trust elements: guarantee & returns, honest shipping times per region,
  real customer reviews, FAQ, contact, legal pages.
- Small curated catalog to start (≈8–15 products, managed in Shopify).

## Non-goals
- No custom backend: products, inventory, checkout, payments stay in Shopify.
- No multi-language / multi-currency logic in v1 (Shopify Markets can add later).
- No product research or supplier sourcing in code.

## Anti-goals (would be a failure even if it works)
- Fake reviews, fake "only 2 left" counters, fake countdowns, fake visitor counts.
- Shipping promises faster than the supplier actually delivers.
- A generic "store of everything" look.

## Constraints
- Builds on the existing stack: Next.js 15 (App Router), React 19, Tailwind 4,
  Shopify Storefront API (`lib/shopify`). Keep the existing data layer.
- Real data needs the owner's `SHOPIFY_STORE_DOMAIN` and
  `SHOPIFY_STOREFRONT_ACCESS_TOKEN`; development and tests must work without them.
- Hosting: Vercel (free tier).
- Keep token/effort usage modest: reuse template components, avoid rewrites.

## Approaches
- **A) Rebrand and extend the Next.js template** – chosen. Professional, fast,
  fully customisable, reuses existing code. Needs Vercel + Shopify token.
- B) Shopify theme only – cheapest, but generic look and repo unused.
- C) Build from scratch – much more effort, no real benefit over A.

## Decided by the owner
- Brand name: **IronDen**. Niche: home fitness. Market: international, English.
- Dropshipping, existing Shopify account. Style: energetic & sporty.
- Trust items: guarantee & returns, shipping info, real reviews, FAQ & contact.

## Builder's calls (proposed, owner may correct)
1. **Branding:** IronDen text logo + icon, dark theme as default, one accent
   colour (e.g. electric orange/lime), bold display font. Replace all
   "Vercel / Next.js Commerce" strings, metadata, OG images, favicon.
2. **Homepage:** hero with claim + CTA, featured products (existing grid),
   trust bar (free returns, secure checkout, shipping, support), short
   "why IronDen" section, FAQ teaser.
3. **Product page:** add a trust block under add-to-cart (guarantee, return
   window, estimated delivery for the visitor's region, secure payment icons),
   collapsible sections (description, shipping & returns), reviews section.
4. **Content pages** (Shipping, Returns & Guarantee, FAQ, Contact, About):
   rendered via the existing `app/[page]` route from Shopify Pages, so the owner
   edits text in Shopify. Builder supplies ready-to-paste English draft texts.
   Legal pages use Shopify policies (privacy, terms, refund).
5. **Shipping times:** one config file mapping regions → delivery-time range;
   shown on product page and shipping page. Owner fills in real supplier times.
6. **Reviews:** a reviews component fed by a pluggable source (Judge.me or
   similar later). Shows nothing (no placeholder stars) until real reviews exist.
7. **Contact:** simple form posting to a mailto/form service, or plain email +
   response-time promise – builder picks the simplest working option.
8. **Footer:** trust badges, payment icons, links to all trust/legal pages.

## Testing & verification
- Add a lightweight unit test setup for new logic (shipping-time lookup,
  reviews visibility, config). `pnpm build` and prettier check must pass.
- Visual check with Playwright screenshots (mobile + desktop) using mocked
  Shopify data where the real store is not connected.

## Left to the builder
Exact colours/fonts, component structure, mock strategy for Shopify in tests,
contact-form mechanism, copywriting of draft texts.

## Owner to-dos (outside code)
- Pick 8–15 products from a supplier (e.g. via a Shopify dropshipping app),
  add them in Shopify with good photos.
- Create Storefront API token; create a free Vercel account.
- Check domain/trademark availability for "IronDen".
- Fill in real shipping times and return conditions.
