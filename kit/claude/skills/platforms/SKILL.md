---
name: platforms
description: "Every outside account your projects use (GitHub, Railway, Vercel, Cloudflare, Supabase): who is signed in, the fix, common jobs, buying a domain. Use before any job on one of them."
triggers: >-
  Use before any job on an outside platform: a deploy, a domain, a DNS record, a database, connecting a repo. Also for which account am I on, why won't this deploy, or buying a domain.
---

# Platforms

Start here so you don't dig through repos to learn who's signed in.

```bash
platforms          # one line per platform: connected as who, or the fix
```

Secrets stay in each tool's own store or the keychain, never in a repo, a note or chat.

## Rules

- **Run `platforms` first, do the job, report the result.** A sign-in is the person's one click:
  run the login yourself so the browser opens, and tell them which button to press.
- **Check the account before anything that costs money or goes live.** The wrong account means
  the site, the bill or the domain lands somewhere nobody can find it.
- **Buying a domain costs money and registers a name and address, so the person says yes first.**
  Cloudflare sells at cost and has free redirects. Read the domain back with `dig NS <domain>`
  after buying, and before saying one hasn't been bought.
- **A Railway service made with `railway up` ignores pushes.** `railway-connect` points it at the
  GitHub repo, and `railway-domain` gives it a clean name. Read the domain back after renaming,
  because a taken name can return success and change nothing.
- **A handoff means their accounts.** When a site becomes someone's, the repo moves to their GitHub
  and the host runs on their account. The proof is their own push going live.

## Not here

Bulk email domains and warmup were in the setup this came from, and they aren't in this kit.
