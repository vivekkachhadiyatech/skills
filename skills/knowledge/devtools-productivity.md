# DevTools & Productivity

A developer-facing deep dive into version control (Git), Linux internals and CLI, code-shipping pipelines, diagram/JSON tooling, performance troubleshooting, SEO, and the open-source/AI tool landscape. Built from 20 ByteByteGo system-design-101 guides.

## Concept index (16 concepts)

1. Git's four storage locations
2. Git command flow (how commands move files)
3. Git commands cheat sheet
4. Git merge vs. Git rebase
5. Git vs. GitHub
6. Linux: five core components
7. Most-used Linux commands (by category)
8. Linux file permissions
9. Linux filesystem hierarchy (FHS)
10. Top 9 causes of 100% CPU usage
11. How companies ship code to production (pipeline)
12. Shipping/quality tooling by company size
13. Diagram-as-code and code-to-diagram tools
14. JSON Crack (JSON visualization)
15. Dev tools by category / AI apps
16. Search Engine Optimization (SEO)

---

## 1. Git's four storage locations

**What it is:** Git stores your code in four places, not two. The common assumption is just "local machine + remote (GitHub)," but Git maintains three separate stores locally plus the remote.

**How it works:** The four locations:
- **Working directory** — where you edit files.
- **Staging area** — a temporary holding location for files queued for the next commit.
- **Local repository** — contains code that has already been committed.
- **Remote repository** — the remote server (e.g. GitHub) that stores the code.

Most Git commands are primarily about moving files between these four locations.

**Practical guidance:** Understanding the four-location model demystifies most Git confusion — e.g. `git add` moves working-directory changes to staging, `git commit` moves staging to the local repo, `git push` moves the local repo to the remote. A change you "made" but did not stage/commit lives only in the working directory and is not tracked history yet.

Diagram: https://assets.bytebytego.com/diagrams/0205-git-workflow.jpg

## 2. Git command flow (how commands move files)

**What it is:** A map of which Git commands move data between the four locations, and in which direction. (This concept merges `how-does-git-work.md` and `git-workflow.md`, which share the same underlying model and diagrams.)

**How it works (from the diagrams):** Left-to-right the stores are Working Directory → Staging Area → Local Repo → Remote Repo.
- **git add** — Working Directory → Staging Area
- **git commit** — Staging Area → Local Repo
- **git push** — Local Repo → Remote Repo
- **git fetch** — Remote Repo → Local Repo (downloads without merging into working files)
- **git merge** — Local Repo → Working Directory (integrates fetched commits into your working files)
- **git pull** — Remote Repo → Working Directory (fetch + merge in one step; spans all the way from remote to working directory)
- **git checkout** — Local Repo → Working Directory (restore/switch working files)
- **git clone** — Remote Repo → Local (initial full copy)

Git is a **distributed** version control system: multiple developers each hold a full local repo and sync via the remote. The workflow diagram shows two developers, each with their own Working Directory → Staging Area → Local Repo chain, both pushing/fetching against a single shared Remote Repo.

**Practical guidance:** `git fetch` is the safe inspect-first option (it does not touch your working files); `git pull` is fetch+merge and can create merge conflicts or unwanted merge commits. When collaborating, fetch and review before merging into shared branches.

Diagram: https://assets.bytebytego.com/diagrams/0202-git-commands.png · https://assets.bytebytego.com/diagrams/0205-git-workflow.jpg

## 3. Git commands cheat sheet

**What it is:** The essential day-to-day Git commands, grouped by task.

**How it works:**
- **Getting started:** `git init` (new repo), `git clone [url]` (clone remote).
- **Making changes:** `git add [file]` (stage), `git commit -m "[message]"` (commit with message), `git status` (working-dir status), `git diff` (working dir vs. staging area).
- **Branching & merging:** `git branch` (list branches), `git branch [name]` (create), `git checkout [name]` (switch), `git merge [name]` (merge named branch into current), `git branch -d [name]` (delete branch).
- **Remotes:** `git remote add origin [url]`, `git push origin [branch]`, `git pull origin [branch]`, `git fetch` (fetch without merging).
- **Undoing changes:** `git reset [file]` (unstage), `git checkout -- [file]` (discard working-dir changes to a file), `git revert [commit]` (create a new commit that undoes a prior commit).

**Practical guidance:** Note the difference between the two undo styles: `git reset`/`git checkout --` throw away work locally (destructive to uncommitted changes), while `git revert` is non-destructive — it adds a new commit that reverses an old one, keeping history intact. Prefer `git revert` for anything already pushed.

Diagram: https://assets.bytebytego.com/diagrams/0201-git-commands-cheat-sheet.png

## 4. Git merge vs. Git rebase

**What it is:** Two ways to integrate changes from one branch into another, with different effects on commit history.

**How it works (from the diagram):** Starting state — `main` has commits A→B→C→D; `feature` branches off B with commits E→F→G.
- **Git merge:** Creates a new commit **G'** on `main` that ties together the histories of both branches. It is **non-destructive** — neither `main` nor `feature` is altered; the branch topology is preserved and you get a merge commit joining D and G.
- **Git rebase:** Moves the feature branch's commits to the head of `main`, replaying each one as a **new** commit (E', F', G') on top of D. The result is a **linear** commit history with no merge commit; the original E, F, G are rewritten.

**Practical guidance:**
- Use **merge** when you want to preserve exactly what happened and when the branch is shared. Cost: a noisier, non-linear history.
- Use **rebase** for a clean, linear history (e.g. tidying your local feature branch before opening a PR). Benefit: linear history; risk: it rewrites commit hashes.
- **The golden rule of rebase: never rebase a public/shared branch.** Rewriting commits others have already pulled will diverge their history and cause painful conflicts.

Diagram: https://assets.bytebytego.com/diagrams/0203-git-merge-git-rebase.jpg

## 5. Git vs. GitHub

**What it is:** Git and GitHub are complementary but distinct tools; they are not the same thing.

**How it works:** High level — Git is focused on version control and code sharing; GitHub is focused on centralized code hosting for sharing with other developers. Key differences:
- Git is a free, open-source version-control **tool**, installed locally on a developer's machine. GitHub is a cloud-based, pay-for-use **service** that runs Git in the cloud.
- **The Linux Foundation** maintains Git. **Microsoft** owns GitHub.
- Git manages versions of edits to files in a repo; GitHub is a place to upload a copy of the Git repository.
- Git does version control and source-code management; GitHub adds hosting, collaboration, and project management.
- Git has minimal external tool configuration; GitHub provides an active marketplace for tool integrations.

**Practical guidance:** You can use Git without GitHub, but you cannot use GitHub without Git. GitHub is one of several hosts (GitLab, Bitbucket are alternatives) layered on top of the Git protocol.

Diagram: https://assets.bytebytego.com/diagrams/0204-git-vs-github.png

## 6. Linux: five core components

**What it is:** A learning map dividing the Linux OS into five components, each with sub-modules to study.

**How it works:**
- **System** — system APIs, device drivers, I/O, buses.
- **Memory** — physical memory, virtual memory, memory mappings, object allocation.
- **Process** — process scheduling, interrupts, threads, synchronization.
- **Network** — network protocols, sockets, NIC drivers.
- **Storage** — file systems, I/O caches, storage devices, file-system implementations.

**Practical guidance:** Use this as a curriculum outline for going from Linux user to systems-level understanding. Each area maps to real diagnostic surfaces (e.g. Process → scheduling issues, Memory → paging/swap, Storage → I/O bottlenecks).

Diagram: https://assets.bytebytego.com/diagrams/0253-learn-linux.png

## 7. Most-used Linux commands (by category)

**What it is:** A categorized map of the most common Linux CLI commands. (Prose lists only the category names; the specific commands below come from pixel-reading the diagram.)

**How it works (commands per category, from the diagram):**
- **File & Directory Management:** `ls`, `pwd`, `cd`, `mkdir`, `rmdir`, `touch`, `cp`, `mv`, `rm`.
- **File Viewing & Editing:** `cat`, `less`, `more`, `nano`, `vim`, `gedit`.
- **Process Management:** `ps`, `top`, `kill`, `killall`, `pstree`, `htop`.
- **System Information:** `uname`, `df`, `du`, `free`, `lscpu`, `lshw`, `lsblk`.
- **User & Group Management:** `passwd`, `useradd`, `userdel`, `usermod`, `groupadd`, `groupdel`, `groups`, `id`.
- **Network Configuration & Monitoring:** `ifconfig`, `ip`, `ping`, `netstat`, `ss`, `traceroute`, `ssh`, `nc`.
- **Package Management:** `apt-get`, `apt`, `yum`, `dnf`, `rpm`, `dpkg`, `snap`, `zypper`.

**Practical guidance:** The package-management list spans multiple distro families — `apt`/`apt-get`/`dpkg` (Debian/Ubuntu), `yum`/`dnf`/`rpm` (RHEL/Fedora), `zypper` (openSUSE), `snap` (universal). Match the command to your distro. For system info, `free` (memory), `df` (disk), `lscpu` (CPU), `lsblk` (block devices) are the quick-triage set.

Diagram: https://assets.bytebytego.com/diagrams/0283-most-used-linux.png

## 8. Linux file permissions

**What it is:** The owner/group/other + read/write/execute model, and its octal notation.

**How it works:**
- **Ownership — three owner classes:** **Owner** (the user who created the file/dir), **Group** (multiple users sharing the same permissions), **Other** (everyone who is not owner or group member).
- **Permissions — three types:** **Read (r)** allows reading a file, **Write (w)** allows changing its content, **Execute (x)** allows running the file.
- **Octal encoding (from the diagram):** each permission triple is a 3-bit number, r=4, w=2, x=1, summed:
  - `000` = 0 = `---` No permission
  - `001` = 1 = `--x` Execute
  - `010` = 2 = `-w-` Write
  - `011` = 3 = `-wx` Write + Execute
  - `100` = 4 = `r--` Read
  - `101` = 5 = `r-x` Read + Execute
  - `110` = 6 = `rw-` Read + Write
  - `111` = 7 = `rwx` Read + Write + Execute
- **Worked example from the diagram:** `rwxrw-r-x` reads as Owner `rwx`=7, Group `rw-`=6, Other `r-x`=5, i.e. mode **765**.

**Practical guidance:** A permission string has 9 characters = 3 classes × 3 bits. To set with `chmod`, compute each class's octal digit (add 4/2/1). Common modes: `755` (owner full, others read+execute — typical for executables/dirs), `644` (owner read+write, others read — typical for files), `700` (owner-only). Directories need `x` to be traversable (`cd` into), not just `r`.

Diagram: https://assets.bytebytego.com/diagrams/0259-linux-permissions-copy.png

## 9. Linux filesystem hierarchy (FHS)

**What it is:** The standardized top-level directory layout under `/`, introduced in 1994 as the **Filesystem Hierarchy Standard (FHS)** to bring order (before it, "individuals constructed their houses wherever they pleased").

**How it works — top-level directories (from the diagram):**
- `/bin` — essential command binaries
- `/boot` — system boot-loader files
- `/dev` — device files
- `/etc` — host-specific, system-wide configuration files
- `/home` — user home directories
- `/lib` — shared library modules
- `/media` — media files such as CD-ROM
- `/mnt` — temporary mounted filesystems
- `/opt` — add-on application software packages
- `/proc` — interface to kernel data structures
- `/root` — home directory for the root user
- `/run` — run-time program data
- `/sbin` — system binaries
- `/srv` — site-specific data served by this system
- `/sys` — virtual directory with information about the system
- `/tmp` — temporary files
- `/usr` — Unix System Resources
- `/var` — files expected to continuously change (logs, spools)

**Practical guidance:** FHS gives software a consistent layout across distributions, though not all distros adhere strictly (some add their own elements). Learn it by exploring: use `cd` to navigate and `ls` to list, treating the filesystem as a tree rooted at `/`. Practical notes: config lives in `/etc`, logs and changing data in `/var`, user data in `/home`, and `/proc`/`/sys` are virtual (kernel-backed, not on disk).

Diagram: https://assets.bytebytego.com/diagrams/0258-linux-file-system-explained.jpg

## 10. Top 9 causes of 100% CPU usage

**What it is:** The common culprits behind pegged CPU, for diagnosis and efficiency tuning. (Per-cause explanations below come from the diagram.)

**How it works — the nine causes:**
1. **Infinite loops** — coding errors where a loop condition never fails.
2. **Background processes** — system services running silently in the background but consuming high CPU (e.g. automatic updates, scheduled scans).
3. **High traffic volume** — web servers overwhelmed by sudden user traffic spikes.
4. **Resource-intensive applications** — CPU-heavy calculations such as video editing and large-scale simulations.
5. **Insufficient memory** — CPU overworked compensating for lack of RAM via excessive paging and swapping.
6. **Concurrent processes** — multiple applications running at the same time, competing for CPU.
7. **Busy waiting** — repeated status-polling/timer checks that keep the processor busy and unavailable for other tasks.
8. **Regular expression matching** — inefficient regex patterns and greedy quantifiers triggering excessive backtracking (catastrophic backtracking).
9. **Malware and viruses** — malicious software hijacking system resources for unauthorized tasks.

**Practical guidance:** Triage order — check `top`/`htop` for the offending process first. Insufficient memory manifests as high CPU because of swap thrashing (check `free`); the fix is more RAM, not more CPU. Busy waiting and infinite loops are code bugs (use blocking waits / event-driven design instead of polling). Regex backtracking is a real DoS surface (ReDoS) — audit user-facing regexes for nested quantifiers.

Diagram: https://assets.bytebytego.com/diagrams/0386-top-9-cases-behind-100-cpu-usage.png

## 11. How companies ship code to production (pipeline)

**What it is:** The typical end-to-end workflow from requirement to production, as a 10-step pipeline.

**How it works:**
1. Product owner creates **user stories** from requirements.
2. Dev team pulls stories from the backlog into a **sprint** (two-week dev cycle).
3. Developers **commit source code** into the Git code repository.
4. A build is triggered in **Jenkins**; source must pass **unit tests, code-coverage threshold, and gates in SonarQube**.
5. On success, the build is stored in **Artifactory**, then deployed to the **dev** environment.
6. Multiple teams' features are tested independently, deployed to **QA1 and QA2**.
7. QA team runs **QA testing, regression testing, and performance testing**.
8. On passing QA, builds deploy to the **UAT** (user acceptance testing) environment.
9. On successful UAT, builds become **release candidates** and deploy to **production** on schedule.
10. The **SRE** (Site Reliability Engineering) team handles production monitoring.

**Practical guidance:** This is the "textbook" enterprise pipeline — note the environment progression dev → QA → UAT → prod, each a quality gate. Quality gates (coverage thresholds, SonarQube static analysis) block bad builds before they promote. Smaller teams collapse these stages (see next concept).

Diagram: https://assets.bytebytego.com/diagrams/0334-ship-to-prod.png

## 12. Shipping/quality tooling by company size

**What it is:** How the ship-to-prod approach scales with headcount — there is no one-size-fits-all.

**How it works:**
- **1–10 employees:** Focus is finding product-market fit; emphasis on delivery and experimentation. Developers use existing free/low-cost tools and handle testing and deployment themselves, watching customer feedback closely.
- **10–100 employees:** Product-market fit found; company scales. Invests more in quality for critical functionality, builds rapid-evolution processes (scheduled deployments, testing procedures), and establishes proactive customer support and alerting.
- **100–1,000 employees:** Go-to-market proven; optimizes engineering efficiency. Buys commercial tools (e.g. Atlassian products), introduces standardization across tools, and adds automation.
- **1,000–10,000+ employees:** Builds experimental tooling and automation to ensure quality and gather feedback at scale. Example: **Netflix's "Test in Production"** strategy, running everything through experiments.

**Practical guidance:** Match process weight to stage — heavy CI/CD gates at a 5-person startup slow experimentation; ad-hoc manual deploys at a 5,000-person company cause outages. Standardization and automation are investments you earn the right to make once the product proves out.

Diagram: https://assets.bytebytego.com/diagrams/0335-ship-to-prod-tools.png

## 13. Diagram-as-code and code-to-diagram tools

**What it is:** Tools that generate diagrams from code instead of manual drawing. (Merges `diagram-as-code.md` and `top-6-tools-to-turn-code-into-beautiful-diagrams.md`.)

**How it works:**
- **Diagram as Code** (the "Diagrams" Python library) — draw cloud system architecture in **Python code**; no design tools needed. Renders directly inside Jupyter Notebooks. Supports providers: **AWS, Azure, GCP, Kubernetes, Alibaba Cloud, Oracle Cloud**, etc. Aimed at prototyping cloud system architectures.
- **Top 6 code-to-diagram tools:** Diagrams, Go Diagrams, Mermaid, PlantUML, ASCII diagrams, Markmap.

**Practical guidance:** Diagram-as-code keeps diagrams in version control and diffable alongside code. Pick by target: **Diagrams / Go Diagrams** for cloud architecture, **Mermaid** for flowcharts/sequence diagrams embedded in Markdown (renders natively on GitHub), **PlantUML** for UML, **Markmap** for mind maps, **ASCII diagrams** for inline plaintext.

Diagram: https://assets.bytebytego.com/diagrams/0173-diagrams-as-code-twitter.jpeg · https://assets.bytebytego.com/diagrams/0382-top-6-tools-to-turn-code-into-beautiful-diagrams.png

## 14. JSON Crack (JSON visualization)

**What it is:** A tool for visualizing JSON files. Nested JSON is hard to read; **JSON Crack generates graph diagrams from JSON files** to make them easy to read.

**How it works:** Feed it a JSON file and it renders the structure as a node/edge graph diagram, exposing nesting and relationships visually.

**Practical guidance:** Reach for it when eyeballing deeply nested API responses or config; the graph view makes structure and missing/mismatched fields obvious in a way raw text does not.

Diagram: https://assets.bytebytego.com/diagrams/0242-json-crack.png

## 15. Dev tools by category / AI apps

**What it is:** Curated lists of productivity tools by category, plus AI apps. (Merges `life-is-short-use-dev-tools.md` and `30-useful-ai-apps-that-can-help-you-in-2025.md` — both are catalog-style.)

**How it works — dev tools by category:**
- **Development environment:** VSCode, IntelliJ IDEA, Notepad++, Vim, PyCharm, Jupyter Notebook.
- **Diagramming:** DrawIO, Excalidraw, mindmap, Mermaid, PlantUML, Microsoft Visio, Miro.
- **AI tools:** ChatGPT, GitHub Copilot, Tabnine, Claude, Ollama, Midjourney, Stable Diffusion.
- **Hosting & deployment:** AWS, Cloudflare, GitHub, Fly, Heroku, Digital Ocean.
- **Code quality:** Jest, ESLint, Selenium, SonarQube, FindBugs, Checkstyle.
- **Security:** 1Password, LastPass, OWASP, Snyk, Nmap.
- **Note-taking:** Notion, Markdown, Obsidian, Roam, Logseq, TiddlyWiki.
- **Design:** Figma, Sketch, Adobe Illustrator, Canva, Adobe Photoshop.

**AI apps (2025) by category:**
- **General purpose:** Perplexity, Anthropic Claude, Grok, ChatGPT, Gemini.
- **Writing code:** Cursor, Replit, Windsurf AI, GitHub Copilot, Tabnine.
- **Productivity:** Adobe (PDF Chat), Gemini for Gmail, Gamma (AI slide decks), WisprFlow (voice dictation), Granola (AI notetaker).
- **Audience building:** Delphi (AI text/voice), HeyGen (video translation), Persona (AI agent builder), Captions (AI video editing), OpusClips (video repurposing).
- **Creativity:** ElevenLabs (AI voices), Midjourney, Suno AI (music), Krea (image enhance), Photoroom (AI image editing).
- **Learning & growth:** Particle News App, Rosebud (AI journal), NotebookLM, GoodInside (parenting), Ash (AI counselor).

**Practical guidance:** These are landscape maps, not endorsements — use them to spot a category you're under-tooled in (e.g. no static analysis? add SonarQube/ESLint; no secrets manager? add 1Password). The AI-coding cluster (Cursor, Copilot, Windsurf, Tabnine, Replit) is the most active area for developer productivity gains.

Diagram: https://assets.bytebytego.com/diagrams/0256-life-is-short-use-dev-tools.png · https://assets.bytebytego.com/diagrams/0039-30-useful-ai-apps-that-can-help-you-in-2025.png

## 16. Search Engine Optimization (SEO)

**What it is:** Making a website search-engine-friendly to rank higher, based on how search engines work.

**How it works — a search engine has 3 stages:**
1. **Crawler** reads page content (HTML) and follows hyperlinks to reach more pages.
2. **Preprocessor** (3 steps): (a) removes HTML tags, stop-words ("a", "an", "the"), and noise (e.g. disclaimers); (b) forms **forward indices and inverted indices** from keywords; (c) computes **hyperlink relationships** (how many links a page has, and how many point to it).
3. **Ranking:** on a user query, the engine uses the indices and ranking algorithms to rank and present results.

**How to rank higher:**
- **Optimize website structure:** make it easy to crawl — remove what the crawler can't read (Flash, frames, dynamic URLs); keep the hierarchy shallow so pages are close to the home page. URLs should be short, descriptive, keyword-bearing, and use **HTTPS**. **Don't use underscores in URLs** — they break tokenization.
- **Choose keywords:** relevant to what you're selling, with business value. A keyword is valuable if it's popularly searched but has fewer competing results.
- **Optimize the page:** the crawler reads HTML, so include concise keyword-rich **title and description**, and relevant keywords in the body. User experience matters too — in **May 2020 Google published Core Web Vitals**, making UX an official ranking factor.
- **External links:** being referenced by a highly-ranked site boosts your ranking. Publish high-quality, useful content to attract backlinks.

**Practical guidance:** The highest-leverage, easily-controlled wins: HTTPS, shallow crawlable structure, short hyphenated (not underscored) keyword URLs, well-written title/description tags, and Core Web Vitals performance. Backlinks from authoritative sites are powerful but earned, not bought.

Diagram: https://assets.bytebytego.com/diagrams/0326-seo.jpg

---

## Sources (20 files)

1. `15-open-source-projects-that-changed-the-world.md` (concept 15 context / open-source landscape)
2. `20-popular-open-source-projects-started-or-supported-by-big-companies.md` (open-source landscape)
3. `30-useful-ai-apps-that-can-help-you-in-2025.md` (concept 15)
4. `5-important-components-of-linux.md` (concept 6)
5. `diagram-as-code.md` (concept 13)
6. `git-commands-cheat-sheet.md` (concept 3)
7. `git-merge-vs-git-rebate.md` (concept 4)
8. `git-vs-github.md` (concept 5)
9. `git-workflow.md` (concept 2)
10. `how-do-companies-ship-code-to-production.md` (concept 11)
11. `how-does-git-work.md` (concepts 1, 2)
12. `json-files.md` (concept 14)
13. `life-is-short-use-dev-tools.md` (concept 15)
14. `linux-file-permission-illustrated.md` (concept 8)
15. `linux-file-system-explained.md` (concept 9)
16. `making-sense-of-search-engine-optimization.md` (concept 16)
17. `most-used-linux-commands-map.md` (concept 7)
18. `top-6-tools-to-turn-code-into-beautiful-diagrams.md` (concept 13)
19. `top-9-cases-behind-100-cpu-usage.md` (concept 10)
20. `what-tools-does-your-team-use-to-ship-code-to-production-and-ensure-code-quality.md` (concept 12)

### Open-source projects landscape (from files 1 & 2)

These two catalog guides are folded here rather than as standalone concepts.

**15 open-source projects that changed the world** (by category):
- Web dev: **Node.js** (JS on the server), **React** (foundation of many web frameworks), **Apache HTTP Server** (versatile web server, inspired many others).
- Data management: **PostgreSQL** (open-source RDBMS alternative to costly systems), **Redis** (cache / message broker / general storage), **Elasticsearch** (search, analyze, visualize large data).
- Developer tools: **Git** (open-source version control), **VSCode** (top source-code editor), **Jupyter Notebook** (share live code, equations, visualizations, text).
- ML & big data: **TensorFlow** (leading ML), **Apache Spark** (big-data processing/analytics), **Kafka** (real-time data pipelines).
- DevOps & containerization: **Docker** (package/deploy apps portably), **Kubernetes** (heart of cloud-native, container orchestration), **Linux** (the OS that democratized software development).

**20 open-source projects started/supported by big companies:**
- **Google:** Kubernetes, TensorFlow, Go, Angular.
- **Meta:** React, PyTorch, GraphQL, Cassandra.
- **Microsoft:** VSCode, TypeScript, Playwright.
- **Netflix:** Chaos Monkey, Hystrix, Zuul.
- **LinkedIn:** Kafka, Samza, Pinot.
- **RedHat:** Ansible, OpenShift, Ceph Storage.

Diagrams: https://assets.bytebytego.com/diagrams/0029-15-open-source-projects-that-changed-the-world.png · https://assets.bytebytego.com/diagrams/0034-20-popular-open-source-projects-by-big-tech.png
