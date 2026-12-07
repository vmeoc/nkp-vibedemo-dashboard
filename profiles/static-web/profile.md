Static web page with the platform UI kit: full-screen photo hero, glass cards, animated numbers, countdown, gallery. Fast to write, looks premium.

# Profile: static-web

Use it for: landing pages, event pages, product or team presentations, campaign
pages - anything that is one page of content without a backend.

`vibe profile static-web` has copied into `app/`:

* `index.html` - a complete page skeleton. Replace every `{{...}}` placeholder.
* `assets/vibe.css`, `assets/vibe.js` - the UI kit. Do NOT edit them.

## How to fill the page quickly (10 minutes max)

1. Run `vibe images "<subject in English>" --count 3` and put the three file
   names in `{{IMAGE 1}}`, `{{IMAGE 2}}`, `{{IMAGE 3}}`, and the credits line in
   the footer.
2. Choose two accent colours that fit the subject in the `<style>` block.
3. Keep the sections that make sense, delete the others (whole `<section>`):
   hero (always), features, stats, story, gallery, quote, cta, footer (always).
   Delete the countdown `<div>` if there is no date. 5 to 7 sections look best.
4. Write short, punchy, concrete texts: a title of 3-7 words, a lead of one or
   two sentences, card texts of one sentence. No lorem ipsum, no `{{` left.
5. Extra CSS: only a few lines in the `<style>` block if really needed.

## Building blocks (classes you can reuse anywhere)

| Need | Markup |
|---|---|
| Highlighted words | `<span class="gradient-text">…</span>` |
| Small label above a title | `<span class="eyebrow">…</span>` |
| Buttons | `<a class="btn btn-primary">`, `<a class="btn btn-ghost">` |
| Card grid | `<div class="grid grid-3">` (or `grid-2`, `grid-4`) of `<div class="card">` |
| Card with photo | `<div class="card card-img"><img src="images/…"><div class="card-body">…</div></div>` |
| Animated number | `<div class="num gradient-text" data-count="250" data-suffix="+">0</div>` |
| Countdown | `<div class="countdown" data-countdown="2027-03-15T09:00:00"></div>` |
| Timeline | `<div class="timeline"><div class="item"><div class="when">09:00</div><h3>…</h3><p>…</p></div></div>` |
| Appear on scroll | add `reveal` (and `d1`, `d2`, `d3` to stagger) |
| Background glow | `<div class="glow" style="top:-120px;left:-160px"></div>` as first child of a section |
