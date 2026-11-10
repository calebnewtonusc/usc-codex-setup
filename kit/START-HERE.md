# Start here

The top half is for Claude or Codex (wherever it says Claude, it means whichever one you're using) and the bottom half is for you. After any pull, just say "Follow kit/START-HERE.md" and it'll take it from there.

## For Claude

Run everything yourself, from the folder above `kit/`. Only stop for what really needs their hands, and when you hit one, finish all the other steps first.

1. If this is a git checkout, save the current commit (`git rev-parse HEAD`) so you can say what's new, then `git pull --ff-only`. If that fails, the folder has its own edits, so tell them and don't force it.
2. If a `profile/about.md` sits next to `kit/`, add `--profile profile` to the next command. If `~/.claude/kit-repo` exists they've installed before, so run `bash kit/install.sh --update`, otherwise `bash kit/install.sh`. Either one sets up Hall too.
3. Hooks and rules only load when a session starts. If you just installed something new, ask them to start a new session and say "Follow kit/START-HERE.md from step 4", then stop.
4. Read `~/brain/ME.md` and `~/brain/NOW.md`. If the "Who you are working with" part of `~/.claude/CLAUDE.md` still says nobody has filled it in, run the `interview` skill with them before anything else.
5. Run `kit status` and `kit test`. If a test fails, show them the output and fix it first.
6. Run `hall doctor`, then run `bash kit/setup-full.sh` in the background. If Homebrew is missing it installs it, and a Mac password box pops up: tell them it's coming and that it wants the password they log in with. Then handle what's left yourself, so they never open Terminal:
   - GitHub. If they have no account, send them to github.com/signup first. If `gh auth status` fails, run `~/.local/bin/gh auth login --web -h github.com -p https` in the background, give them the one-time code it prints, and open the link for them. When it finishes, run `gh auth setup-git`. If git has no email set yet, set its name and email from their GitHub account (gh api user gives the login and id) using GitHub's noreply address, id+login@users.noreply.github.com, so their real email never lands in a commit.
   - Their copy. If this folder isn't a git checkout (a downloaded ZIP or tarball), clone the repo named on the repo= line of profile/settings into a code folder in their home (gh for a private repo, plain git for a public one), run `bash kit/install.sh --update` from the clone, and tell them to open that folder from now on.
   - Mac permissions. If `hall doctor` or a tool says one's missing, open that exact settings page for them.
   - The only things they ever do by hand: click Install in Apple's window, type their Mac password in the box, type the GitHub code, and flip permission switches.
7. Tell them what's new in plain English, from `git log --oneline <the commit you saved>..HEAD` (the last 10 on a first install). Skip what doesn't change anything for them, and finish with what's left for them to do, or that nothing is.

## For you

Think of Claude as a really fast teammate that forgets everything at the end of the day. This kit is everything that keeps it on your work.

Rules are your style guide. They're in `~/.claude/rules`, and Claude reads them so everything comes out your way, with `~/.claude/CLAUDE.md` as the page about you.

Skills are specialists Claude calls in when a job needs them, like `deep-research` for a hard question or `debugging` when something's broken. It doesn't carry them around all day.

Hooks are little scripts that run every single time, whether Claude remembers or not. One stops it deleting your stuff, one won't let it say "done" without proof, and one makes you guess what's about to happen, because that's how you stay sharp. If one gets in your way, `kit off` it.

Memory lives in `~/brain`: who you are and what you're working on, so the next session picks up where this one ended. It's plain text and it's yours, so read it and fix it. It also saves what you ask Claude in `~/brain/asks.jsonl` so nothing you asked for gets lost, with passwords and keys blanked as best it can. Nothing leaves your Mac, and `kit off ask-capture.sh` stops it.

Learning from corrections is my favorite part. When you correct Claude, the `learn-from-corrections` skill writes the lesson down as a rule or a test, so you never have to say it twice.

Hall is the folder this kit lives in. `hall shots` finds the cuts in a video, `hall transcript` writes out what's said, `hall check` shows the lines in a draft that read generated, and if you're at USC, `usc lockin` shows your classes and what's due. You don't have to remember any of it, just tell Claude what you want.

Making it yours: type `/customize` and say what you want different in normal words. `kit status` shows what's running, `kit off` stops a hook and keeps it off through updates, and `kit on` brings it back.

Getting updates: tell Claude "pull my kit and follow kit/START-HERE.md", or run `kit update`. It backs up whatever it replaces in `~/.claude/backups`, and it never touches `~/.claude/CLAUDE.md` or `~/brain`.

Text me if anything's weird, I mean it.

Caleb
