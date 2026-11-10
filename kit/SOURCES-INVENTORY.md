# Everything in my setup, and where it went

One line per skill, bin and tool in my own setup gives its destination or the reason it stayed out. Hooks are listed in `SOURCES.md`, and `tests/inventory-check.sh` checks both lists against the source.

## Skills

advisor-kit: ported to claude/skills/advisor-kit
agent-history: ported to claude/skills/agent-history
agent-setup: ported to claude/skills/agent-setup
animated-video: ported to claude/skills/animated-video
asa: not ported, it answers from notes on someone else's paid course, which aren't mine to share
audio-brief: ported to claude/skills/audio-brief
big-plan: handled in the learning loop batch, see claude/skills/big-plan
call-coach: not ported, its live coaching needs the call-listen, room-capture and meeting tools below, and its examples are my client calls. pasted-call covers a pasted transcript
cinematic-scroll: ported to claude/skills/cinematic-scroll
clay-navigation: not ported, drives a paid sales data tool through its own engine, client work
clone-site: ported to claude/skills/clone-site
college-coach: not ported, built entirely around coaching real applicants by name, so nothing is left once they're out
community-content: ported to claude/skills/community-content
coursework: ported to claude/skills/coursework
creative-video: ported to claude/skills/creative-video
debugging: ported to claude/skills/debugging
deep-research: ported to claude/skills/deep-research
demo: ported to claude/skills/demo
diagram: ported to claude/skills/diagram
find-email: ported to claude/skills/find-email
graph-engineering: ported to claude/skills/graph-engineering
grilling: ported to claude/skills/grilling
gtme-interview: not ported, drills for a sales engineering interview on a paid tool's procedures, tied to my companies
handwriting: ported to claude/skills/handwriting
hud: ported to claude/skills/hud
inference-engineering: ported to claude/skills/inference-engineering
interface: ported to claude/skills/interface
jev: not ported, needs a paid classifier service and its key
jev-browse: not ported, needs a paid classifier service and its key
kit-builder: ported to claude/skills/kit-builder
kyber-surfaces: not ported, needs bin/kyber-surfaces and its graph, about 4,000 lines tied to my messages, mail and people store
launch-funnel: ported to claude/skills/launch-funnel
lecture-notes: ported to claude/skills/lecture-notes
life-context: ported to claude/skills/life-context
life-ops: ported to claude/skills/life-ops
list-audit: not ported, a front door to my sales engine, tied to my companies
mac-act: ported to claude/skills/mac-act
mac-apps: ported to claude/skills/mac-apps
mac-brief: not ported, needs a morning brief engine that reads texts through tools this kit doesn't have
mac-control: ported to claude/skills/mac-control
mac-db: not ported, reads and writes Apple's private databases directly, including other people's messages, too risky to hand someone new to code
mac-debug: ported to claude/skills/mac-debug
mac-followups: not ported, scans your texts through the people store and a texts tool this kit doesn't have
mac-permissions: ported to claude/skills/mac-permissions
mac-runtime: not ported, needs the source kit's `chewie plan` compiler, which isn't here
mac-see: ported to claude/skills/mac-see
manim: ported to claude/skills/manim
nalana: ported to claude/skills/nalana
negotiation-call-prep: ported to claude/skills/negotiation-call-prep
openspec: ported to claude/skills/openspec
order-for-me: ported to claude/skills/order-for-me
oss-apps: ported to claude/skills/oss-apps
pasted-call: ported to claude/skills/pasted-call
people: not ported, needs a local database of everyone in your life, built from your messages, which this kit doesn't keep
platforms: ported to claude/skills/platforms
ponytail: ported to claude/skills/ponytail
prospect-brief: ported to claude/skills/prospect-brief
reflect: ported to claude/skills/reflect
repo-health: ported to claude/skills/repo-health
reverse-engineering: ported to claude/skills/reverse-engineering
reviewing-changes: ported to claude/skills/reviewing-changes
rsi: handled in the learning loop batch, see claude/skills/rsi
screen-time: ported to claude/skills/screen-time
second-brain: ported to claude/skills/second-brain
setup: not ported, installs the source kit itself. install.sh and START-HERE.md do this job here
shipping: ported to claude/skills/shipping
site-spec: ported to claude/skills/site-spec
skill-forge: ported to claude/skills/skill-forge
skill-training: ported to claude/skills/skill-training
spiderverse-style: ported to claude/skills/spiderverse-style
stack-rules: ported to claude/skills/stack-rules
startup-finance: ported to claude/skills/startup-finance
study-guide: ported to claude/skills/study-guide
study-system: ported to claude/skills/study-system
team: not ported, a task board for my own team
texts: not ported, reads other people's messages through tools that aren't here
venture-validation: ported to claude/skills/venture-validation
video-edit: ported to claude/skills/video-edit
video-script: ported to claude/skills/video-script
web-apis: ported to claude/skills/web-apis
welcome: ported to claude/skills/welcome
what-can-this-do: ported to claude/skills/what-can-this-do
whoop: not ported, needs a WHOOP band and a developer app, plus a 900 line client
your-data: ported to claude/skills/your-data

## Bins

agent-history: ported to bin/agent-history
agent-nice: not ported, wraps every agent CLI to run at low priority for my 16-tab habit, one tab doesn't need it
agents: not ported, needs the session board library and a paid classifier
ai-scan: ported to bin/ai-scan
amber-redact: not ported, tied to my companies
amber-user: not ported, tied to my companies
api-grow: not ported, logs browses for the api engine, which isn't here
app-revive: ported to bin/app-revive
backlog: not ported, needs my private notes repo. work-ledger does this job here
bb: not ported, opens Blackboard pages through a school setup that isn't USC's
best-pass: ported to bin/best-pass
bootstrap.sh: not ported, bootstraps the source kit. install.sh does this job here
brain-pull-safe: not ported, syncs my phone's notes into my notes repo
brain-rerank: not ported, reranks a search with a model. bin/brain answers with no model on purpose
brand-grab: ported to bin/brand-grab
break-it: ported to bin/break-it
brief-audio: ported to bin/brief-audio
brightspace: ported to hall/bin/brightspace
brightspace-sync: ported to hall/bin/brightspace-sync
browser-bridge: not ported, lets a browser model drive the Mac, a large hole to open with nobody watching it
call-listen: not ported, 1,500 lines of live sales coaching on a call, records other people
call-pill: not ported, needs the HUD's call surface
call-practice: not ported, sales call practice for my companies
call-watch: not ported, offers to record calls, records other people
case-study: ported to bin/case-study
chatgpt-bridge: not ported, needs a Homebrew Python and my ChatGPT tab setup
chatgpt-gateway: not ported, a remote control channel into this Mac from a chat tab, a large hole
chatgpt-tab: not ported, drives a signed-in ChatGPT tab, breaks with every UI change
chewbacca: not ported, the source kit's own CLI. The kit command and each tool on the path do its jobs
chewbacca-api: not ported, needs Node 22 and a compiled upstream engine plus sessions per site. The web-apis skill keeps the method
chewbacca-apps: not ported, manages my team's apps folder
chewbacca-bridge: not ported, exposes my tools to a browser agent
chewbacca-browser: not ported, exposes my tools to a browser agent
chewbacca-call-doc: not ported, makes sales call docs through a Google tool this kit doesn't install
chewbacca-chat: not ported, runs a chat homeserver over every network you use, reads other people's messages
chewbacca-claude-jobs: not ported, a Node job runner for the source kit's daemon
chewbacca-clay: not ported, 2,400 lines against a paid sales data tool, client work
chewbacca-cloud: not ported, deploys my CRM and connector
chewbacca-daemon: not ported, the source kit's background daemon, which runs jobs for tools listed here as not ported
chewbacca-docs: not ported, needs a source build of genoffice to read and edit Office files
chewbacca-email: not ported, connects inboxes with an OAuth client this kit doesn't have, and reads other people's mail
chewbacca-google: not ported, needs an OAuth client of your own, about an hour of setup. Tell Claude when you want it
chewbacca-groupme: not ported, reads other people's messages from a signed-in tab
chewbacca-ig: not ported, reads with a signed-in session. ig-read does single posts without one
chewbacca-jobs: not ported, a queue for a Mac running dozens of tabs, tied to the daemon and its state database
chewbacca-land: not ported, lands work into my shared repo around other tabs. One person pushing doesn't need it
chewbacca-launch: not ported, opens sessions in my desktop setup
chewbacca-linkedin: not ported, scripted reads from a signed-in LinkedIn get sessions revoked
chewbacca-lockdown: not ported, touches a proctoring browser's setup
chewbacca-mcp: not ported, serves my people store and ledger as an MCP server
chewbacca-node: not ported, pins node for launchd jobs, and this kit has no node jobs on a timer
chewbacca-office: not ported, Microsoft 365 reads with a sign-in I built for my own setup
chewbacca-pdf: ported to bin/md-pdf
chewbacca-permissions: not ported, walks grants through the HUD's glass. The mac-permissions skill does this by hand
chewbacca-photo: not ported, pulls photos of people from my texts and Contacts
chewbacca-products: not ported, syncs files across my products
chewbacca-slack: not ported, wraps a Slack CLI this kit doesn't install, reads other people's messages
chewbacca-usc: ported to hall/bin/chewbacca-usc
chewbacca-welcome: not ported, its six questions live in the welcome skill now, with answers saved to ~/brain
chewbacca-whatsapp: not ported, reads other people's messages
chewbacca-whoop: not ported, needs a WHOOP band and a developer app
chewbacca-x: not ported, reads with a signed-in session
chrome-js: ported to bin/chrome-js
claude-tab: not ported, drives Claude tabs in VS Code through accessibility for my multi-tab setup
clay-balance: not ported, client work
clay-build: not ported, client work
clay-fixture-check: not ported, client work
clay-go: not ported, client work
clay-inbox: not ported, client work
clay-map: not ported, client work
clay-review: not ported, client work
closeout: not ported, reads my board, brain and worktree layout. The done-needs-proof and unfinished-work hooks do this job here
code-slop: ported to bin/code-slop
consolidate: not ported, reads a scars cache from my hooks that this kit doesn't produce
contact-photo: ported to bin/contact-photo
contacts-bulk: not ported, rewrites every Contacts card in one pass, too risky to hand someone new to code
context-budget: ported to bin/context-budget
corpus: ported to bin/corpus
course-ingest: not ported, reads Blackboard Ultra, and USC runs Brightspace. Hall does this job here
coursework: ported to hall/bin/coursework
craft-gate: ported to bin/craft-gate
decision-inbox: not ported, a queue of decisions fed by my daemon
decision-lab: not ported, needs a paid classifier service
decisions: not ported, reads a paid classifier's log
demo-shoot: not ported, needs a Node library and playwright-core wired up
discovery: ported to bin/discovery
durable-check: not ported, reads my memory repo's commit habits. learn-from-corrections covers this
edit-cut: ported to bin/edit-cut
edit-dna: ported to bin/edit-dna
evolve: not ported, tries kit changes in a scratch tree against my test suite, which isn't here
fanout: not ported, needs a paid classifier and your texts
fitness: not ported, scores the source kit against its own suite
granola-import: not ported, imports other people's words into my meeting store. Paste a call and pasted-call handles it
graph-fuse: ported to bin/graph-fuse
gtm: not ported, a front door to my sales engine, tied to my companies
gtm-memory: not ported, tied to my companies
gtme: not ported, tied to my companies
gtme-dedupe: not ported, tied to my companies
gtme-dnc: not ported, tied to my companies
gtme-grade: not ported, tied to my companies
gtme-graph: not ported, tied to my companies
gtme-interview: not ported, tied to my companies
gtme-investors: not ported, tied to my companies
gtme-learning: not ported, tied to my companies
gtme-library: not ported, tied to my companies
gtme-lookup: not ported, client work
gtme-math: not ported, tied to my companies
gtme-portfolio: not ported, tied to my companies
gtme-reply: not ported, tied to my companies
gtme-rules: not ported, tied to my companies
gtme-score: not ported, tied to my companies
gtme-signals: not ported, tied to my companies
guide: ported to bin/guide
handoff-check: not ported, its patterns were tuned on my replies. The no-homework hook does this job here
higgsfield-shot: ported to bin/higgsfield-shot
hud: ported to bin/hud
hud-accounts: not ported, picks the runtime for the voice loop, which isn't here
hud-agent.md: not ported, the voice loop's prompt, and the voice loop isn't here
hud-autostart: not ported, restarts the HUD at login. install-hud.sh owns how it starts here
hud-codex: not ported, a model backend for the voice loop
hud-context: not ported, feeds the voice loop what's on screen
hud-gemini: not ported, a model backend for the voice loop
hud-guide: ported to bin/hud-guide
hud-listen: not ported, 5,100 lines of voice loop tied to my texts, people and models. The HUD still draws without it
hud-music: not ported, 1,500 lines for playing music by voice, and the voice loop isn't here
hud-ollama: not ported, a model backend for the voice loop
hud-runtime: not ported, records which agent the voice loop uses
hud-speak: not ported, reads replies aloud for the voice loop. brief-audio makes audio files here
hud-verse: ported to bin/hud-verse
hud-watch: not ported, its checks read my calendar, mail and deadlines through tools this kit doesn't have
ig-read: ported to bin/ig-read
ingest: ported to bin/ingest
install-plynn.sh: not ported, installs a dictation app from a fork. Tell Claude if you want dictation
intro: not ported, needs the people store
jev: not ported, needs a paid classifier service
jev-browse: not ported, needs a paid classifier service
jev-patches: not ported, patches for that classifier's browser tool
kit-debt: not ported, reads my session receipts and team memory
kits: ported to bin/kits
kyber-genui: not ported, 2,500 lines of generated HUD surfaces on a model and my data
kyber-sessions: not ported, runs agent sessions on the HUD through an engine that isn't here
kyber-surfaces: not ported, live HUD panels tied to my messages, mail and people store
learn: not ported, reads my memory stores. bin/brain lesson does this job here
lib: partly ported to bin/lib, only the helpers the ported tools need. The rest are the libraries of tools listed here as not ported
list-audit: not ported, a front door to my sales engine, tied to my companies
list-gate: not ported, a front door to my sales engine, tied to my companies
list-sift: not ported, needs a paid classifier service
live-check: not ported, runs the source kit's checks against live apps
llms-txt: ported to bin/llms-txt
logo-fetch: ported to bin/logo-fetch
mac-db: not ported, reads and writes Apple's private databases, too risky to hand someone new to code
mac-use: not ported, needs browser-use's macOS agent and moves the real mouse with a model at the wheel. peekaboo does this step by step
mac_use_chatgpt.py: not ported, part of mac-use
mac_use_claude.py: not ported, part of mac-use
mac_use_cli.py: not ported, part of mac-use
main-ci: not ported, runs my suite against my main on this Mac
maintain: not ported, runs the source kit's loops
mcp-hub: not ported, shares MCP servers across many tabs. One tab doesn't need it
meeting-autopilot: not ported, records every meeting with no press, records other people
meeting-live: not ported, reads a meeting recording in progress, records other people
meeting-reflect: not ported, reads my recorded meetings
method: ported to bin/method
model-route: not ported, needs a paid classifier service
name-check: ported to bin/name-check
orphan-reap: ported to bin/orphan-reap
oss-apps: ported to bin/oss-apps
page-render: ported to bin/page-render
peekaboo: not ported, a wrapper for my install. Brewfile installs the real one
peel: ported to bin/peel
people: not ported, the local database of everyone in your life, built from your messages
perplexity-tab: not ported, drives a signed-in tab, breaks with every UI change
phone-mirror: not ported, copies my setup into my notes repo
plan-check: ported to bin/plan-check
platforms: ported to bin/platforms
portal: not ported, needs the HUD's hand tracking portal setup and a built app. apps/hud has its source
preflight: not ported, previews setup.sh. install.sh --dry-run does this job here
propose: not ported, writes fixes headless from a reflect loop that isn't here
propose-voice.md: not ported, the prompt for propose
prose-check: ported to bin/prose-check
qr: ported to bin/qr
quote-check: ported to bin/quote-check
railway-attach: ported to bin/railway-attach
railway-connect: ported to bin/railway-connect
railway-domain: ported to bin/railway-domain
ratio-check: ported to bin/ratio-check
reading-check: ported to bin/reading-check
realm-engine: not ported, builds and runs another app's engine
realm-ui: not ported, serves another app's interface on the HUD, cut from the hud skill
recur: ported to bin/recur
reddit: ported to bin/reddit
reel-assemble: ported to bin/reel-assemble
reel-check: ported to bin/reel-check
reflect: not ported, reads my voice logs. The reflect skill and agent-history do this job here
repo-graph: ported to bin/repo-graph
repo-safe-to-remove: ported to bin/repo-safe-to-remove
resolve: ported to bin/resolve
review-cross: not ported, needs review-gate's receipts and a Codex account. The code-reviewer agent does this job here
review-gate: not ported, binds Codex reviews to receipts for a shared repo. The code-reviewer agent does this job here
rfp-extract: ported to bin/rfp-extract
room-capture: not ported, records the room, other people included
room-listen: not ported, transcribes the room live, other people included
route-label: not ported, labels my router's logs
scars: not ported, reads this kit's own git log of fixes from my repo layout and a cache my hooks fill
scrape: ported to bin/scrape
screen-time: ported to bin/screen-time
secret-scan: ported to bin/secret-scan
send-file: not ported, sends iMessages to other people
seo-check: ported to bin/seo-check
sim-reap: ported to bin/sim-reap
site: not ported, a registry of sites built on the api engine, which isn't here
site-fast: not ported, needs a paid classifier service
site-gate: ported to bin/site-gate
skill-refs-check: ported to bin/skill-refs-check
skill-scan: ported to bin/skill-scan
slop-check: ported to bin/slop-check
stays: ported to bin/stays
superassistant: not ported, the memory of the voice loop, which isn't here
tab-rescue: not ported, finds my tabs that died on usage limits
tabs: ported to bin/tabs
task-graph: ported to bin/task-graph
team: not ported, a task board for my own team
text-blast: not ported, sends messages to lists of people
text-command: not ported, a text-to-agent bridge, reads your messages all day
text-group: not ported, sends messages to other people
textbook: ported to bin/textbook
texts-photos: not ported, pulls other people's photos from your texts
ui-proof: ported to bin/ui-proof
untrusted-screen: not ported, its check needs a paid classifier. The untrusted-content hook covers this here
usc-food: not ported, a mobile ordering flow tied to one sign-in, and it can spend money
ux-decision: not ported, needs decision-lab's paid classifier
ux-do: not ported, needs a paid classifier service
ux-learning: ported to bin/ux-learning
ux-policy: ported to bin/ux-policy
voice-check: ported to bin/voice-check
web-record: ported to bin/web-record
weft-box: not ported, part of a build system with its own VM, not here
weft-build: not ported, part of a build system with its own VM, not here
weft-mcp: not ported, part of a build system with its own VM, not here
weft-view: not ported, part of a build system with its own VM, not here
work-ledger: ported to bin/work-ledger

## Tools

agent_context.py: not ported, loads my private context stores. CLAUDE.md imports do this here
agent_runtime.py: not ported, installs the source kit across runtimes. install.sh does this here
agent_skills.py: not ported, links a shared skill library the kit doesn't use
agents_md.py: not ported, exports the source kit's instructions. install.sh --codex does this here
ask_lookup_eval.py: not ported, an eval for a hook of mine, on my prompts
backend_health.py: not ported, checks the source kit's backend
break_it.py: ported to bin/break-it
build_setup_app.sh: not ported, builds the source kit's installer app
case_study.py: ported to bin/case-study
changelog.py: not ported, writes a changelog from the source kit's version tags, which this repo doesn't use
chatgpt: not ported, goes with chatgpt-tab
checksums.py: not ported, manages the source kit's install manifest
claude_md_dedupe.py: not ported, handles the source kit's own CLAUDE.md layering
claude_md_scrub.py: not ported, removes retired lines from my installed CLAUDE.md
clay_contracts.mjs: not ported, client work
clay_fixture_check.py: not ported, client work
clay_review.py: not ported, client work
codex_context.py: not ported, a compatibility shim
codex_execution_evidence.py: not ported, needs the Codex hook adapter
codex_hooks.py: not ported, the Codex hook adapter. Hooks live with the hook batch
codex_integrations.py: not ported, imports MCP connections from my config
codex_launch_consent.py: not ported, needs the Codex hook adapter
codex_skills.py: not ported, a compatibility shim
commands.py: not ported, audits the source kit's commands
committed_checksums.py: not ported, manages the source kit's install manifest
context_cost.py: not ported, estimates my setup's load cost. bin/context-budget measures the real thing
context_import.py: not ported, 700 lines around my people store. The life-context skill does this by hand
counts.py: not ported, keeps the source kit's README counts
decision_evals.py: not ported, evals for my classifiers
decision_lab.py: not ported, needs a paid classifier service
decks: not ported, builds decks for my classes through a Google tool this kit doesn't install
discovery.py: ported to bin/discovery
dough_home.py: not ported, tied to my companies
evals.py: not ported, runs the source kit's evaluations against its own model runner
export-people-csv.py: not ported, needs the people store
export-people-everything.py: not ported, needs the people store
first_minute_bench.sh: not ported, benchmarks the source kit's install
first_win.py: ported to bin/week-in-git
fixed.py: not ported, tracks an item list in the source kit's docs
frontmatter.py: ported to bin/skill-frontmatter
gtm.py: not ported, tied to my companies
gtm_memory.py: not ported, tied to my companies
gtme_accounts.py: not ported, tied to my companies
gtme_config.py: not ported, tied to my companies
gtme_dedupe.py: not ported, tied to my companies
gtme_dnc.py: not ported, tied to my companies
gtme_dns.py: not ported, tied to my companies
gtme_done.py: not ported, tied to my companies
gtme_grade.py: not ported, tied to my companies
gtme_graph.py: not ported, tied to my companies
gtme_interview.py: not ported, tied to my companies
gtme_investors.py: not ported, tied to my companies
gtme_jev.py: not ported, tied to my companies
gtme_learning.py: not ported, tied to my companies
gtme_lessons.py: not ported, tied to my companies
gtme_library.py: not ported, tied to my companies
gtme_lists.py: not ported, tied to my companies
gtme_lookup.js: not ported, client work
gtme_math.py: not ported, tied to my companies
gtme_operator.py: not ported, tied to my companies
gtme_pipeline.py: not ported, tied to my companies
gtme_portfolio.py: not ported, tied to my companies
gtme_presend.py: not ported, tied to my companies
gtme_ready.py: not ported, tied to my companies
gtme_recovery.py: not ported, tied to my companies
gtme_reply.py: not ported, tied to my companies
gtme_reply_eval.py: not ported, tied to my companies
gtme_rules.py: not ported, tied to my companies
gtme_score.py: not ported, tied to my companies
gtme_signals.py: not ported, tied to my companies
gtme_solo.py: not ported, tied to my companies
hook_bench.py: not ported, measures my hook stack
hookd_replay.py: not ported, replays through a compiled hook daemon this kit doesn't have
hooks_sync.py: not ported, syncs my hooks across checkouts
host_hooks.py: not ported, runs hooks in other hosts. Claude Code is the only host here with hooks
host_install.py: not ported, registers hooks in other hosts
host_mcp.py: not ported, copies MCP servers between hosts from my config
hud_runtime.py: not ported, goes with hud-runtime
hybrid_route.py: not ported, routes skills with a paid classifier
hybrid_route_eval.py: not ported, needs hybrid_route
inventory.py: not ported, inventories my Mac's installed tools
jev.py: not ported, needs a paid classifier service
kit_runtime.py: not ported, serves my tools from a clean copy for many tabs
lessons_audit.py: not ported, audits my memory stores
linkcheck.py: ported to bin/linkcheck
llms_txt.py: ported to bin/llms-txt
lockdown_ard: not ported, touches a proctoring browser and remote access settings
manifest_guard.py: not ported, guards the source kit's manifest
mcp_setup.py: not ported, 1,000 lines around a server catalog of mine. claude mcp add does this, see agent-setup
md_usage.py: not ported, audits the source kit's markdown
memory_compact.py: not ported, compacts my memory index, and ~/brain is far smaller
merge_regen.py: not ported, merge drivers for the source kit's generated files
mine_asks.py: not ported, makes evals from my requests. corpus reads the same history here
missing_eval.py: not ported, scored against my hand labels
needs_you_eval.py: not ported, scored against my hand labels
no_prompts.py: not ported, turns off permission prompts everywhere, and someone new to code should keep them on
oss_apps.py: ported to bin/oss-apps
oss_apps_build.py: not ported, rebuilds the catalog over the network. The built catalog ships in bin/lib/oss-apps.json
people_amber.py: not ported, tied to my companies
people_list_csv.py: not ported, needs the people store
platforms.py: ported to bin/platforms, rewritten without my accounts and bulk email domains
product_sync.py: not ported, syncs files across my products
proof_stats.py: not ported, only my benches use it
public_scan.py: ported to bin/public-scan
rea_kit.py: not ported, 1,000 lines of front door for REA. REA's own MCP setup is in the reverse-engineering skill
recall_gate.py: not ported, manages my memory index mode
recipe.py: not ported, needs the procedure library, a large store of my own tasks
resolve.py: ported to bin/resolve, rewritten without the people store
review_cross.py: not ported, needs review-gate's receipts and a Codex account
review_gate.py: not ported, binds Codex reviews to receipts for a shared repo
review_snapshot.py: not ported, part of review-gate
review_task_scope.py: not ported, part of review-gate
rfp_extract.py: ported to bin/rfp-extract
route_tune.py: not ported, tunes my routers on my labels
rule_checks.py: not ported, audits the source kit's rules
send_approval.py: not ported, approvals for sending from my outbound engine
send_policy.py: not ported, policy for my outbound engine
setup_app: not ported, the source kit's installer app
shared_checks.py: not ported, shared checks for runtimes this kit doesn't adapt
skill_match.py: ported to bin/skill-match
skill_requires.py: not ported, feeds the source kit's doctor. bin/skill-refs-check covers dead references here
skill_route_eval.py: not ported, scored on my labeled prompts
skill_route_phrases.py: not ported, learned from my labeled prompts
skill_route_shadow.py: not ported, needs a paid classifier service
source_sync.py: not ported, syncs the source kit's checkout
stale_scan.py: not ported, part of review-gate
steering_rate.py: not ported, counts my corrections from my transcripts. corpus and recur do this here
stranger_first_turn.mjs: not ported, tests the source kit's first run
stranger_run.py: not ported, times the source kit's install
tabs.py: ported to bin/tabs
target_accounts.py: not ported, client work
task_graph.py: ported to bin/task-graph
team.py: not ported, a task board for my own team
team_index.py: not ported, indexes my team's memory
tools_link.py: not ported, links the source kit's tools. install.sh puts bin on the path here
train_bigwork_probe.py: not ported, trains a probe on my prompts
triggers.py: not ported, tests the source kit's skill routing
trust.py: not ported, its statement is about the source kit's data. your-data covers this
usage_report.py: not ported, counts my kit's usage
ux_decision.py: not ported, needs decision-lab
ux_learning.py: ported to bin/ux-learning
ux_policy.py: ported to bin/ux-policy
verdicts.py: not ported, a log for my classifiers and guards
waterfall_copy.py: not ported, client work
work_ledger.py: ported to bin/work-ledger
write_log.py: not ported, a change log for shared hooks across many tabs
writelog_parity.py: not ported, part of write_log
