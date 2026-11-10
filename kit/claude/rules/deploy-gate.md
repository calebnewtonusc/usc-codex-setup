---
paths:
  - "**/vercel.{json,ts}"
  - "**/{Dockerfile,docker-compose.yml,fly.toml,railway.json,netlify.toml}"
  - "**/.github/workflows/**"
  - "**/{next,vite,astro,nuxt}.config.*"
---

# Deploy gate

Loads before a site or app goes live. Think of it as the last check before a print goes to
the festival. Skip any line that doesn't apply, like a build step on a plain HTML site, and
say which ones you skipped.

```
BEFORE
[ ] The build passes locally, with no errors
[ ] Lint and type checks pass, if the project has them
[ ] No .env files staged in git
[ ] No hardcoded localhost URLs (grep -r "localhost" src/)
[ ] No console.log in the paths that matter
[ ] Every env var is set on the host, and the app's public URL points at production

THE PAGE
[ ] ux-lint on the changed files, findings read
[ ] ui-proof capture <url>, and you opened the screenshots
[ ] site-gate check <every page url> exits 0, where Playwright is installed
[ ] It works at 375px, with no sideways scroll
[ ] All images have alt text, no broken links
[ ] Every button and link goes where it says

SPEED
[ ] A Lighthouse run on the production URL, with anything under 90 read and explained
[ ] Large images and video are compressed, with a poster frame for video
[ ] Above-the-fold images load first

AFTER
[ ] Open the production URL and watch it load
[ ] Walk the main path end to end
[ ] Read the host's deploy logs for runtime errors
[ ] On a plain static site, send no-cache for the main script, then fetch it and see the
    new code. Without that, browsers can keep the old script after a redeploy
[ ] Load the live URL on a real phone and a laptop
[ ] seo-check <url> says it can be indexed, if people should find it in search
```
