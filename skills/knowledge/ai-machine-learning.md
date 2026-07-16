# AI & Machine Learning — Deep-Dive Knowledge

Developer-facing reference for building AI and data systems, distilled from the ByteByteGo system-design-101 "AI & Machine Learning" guides. Covers LLM internals, agent design, data infrastructure, the open-source AI toolchain, and hands-on data wrangling.

## Concept index (8 concepts)

1. How ChatGPT works (training + inference)
2. What is an AI agent
3. Data pipelines overview
4. The open-source AI stack
5. DeepSeek R1 (cost-efficient reasoning model)
6. ChatGPT timeline (how we got here)
7. Key data terms
8. 5 Pandas functions to merge data

---

## 1. How ChatGPT works

**What it is**
ChatGPT is a decoder-only transformer (GPT) served behind a two-sided safety wrapper. Understanding it splits cleanly into two parts: how the model is *trained*, and what happens at *inference* when a user submits a prompt. (Note from source: OpenAI hasn't published all details, so some diagram specifics are approximations.)

**How it works — Training**
Two stages:

- **Pre-training.** Train a GPT (decoder-only transformer) on a large chunk of internet data. Objective: predict the next word given a sentence, producing output that is grammatically correct and semantically meaningful, mirroring the training corpus. After this stage the model can *complete* sentences (e.g. "two plus two is" → "equal to four.") but cannot yet *answer questions*. The diagram cites concrete figures for the GPT-3.5-class model: **175B parameters, ~300B training tokens, vocab size ~50K**.
- **Fine-tuning** — a 3-step process that turns the completion model into a Q&A assistant:
  1. **Supervised fine-tune.** Collect (question, answer) pairs (demonstration data) and fine-tune the pre-trained model to generate answers like the training data.
  2. **Reward model (RM).** Collect (question, several answers) and train a reward model to rank answers from most to least relevant.
  3. **RL with PPO.** Use reinforcement learning (PPO optimization) against the reward model so answers become more accurate. Output is the deployed ChatGPT model.

**How it works — Answering a prompt** (inference-time safety pipeline):
1. User enters the full question.
2. Question → **content moderation** (safety-guideline filter for inappropriate input).
3–4. If it passes ("Safe? Y"), route to the ChatGPT model; if it fails ("Safe? N"), skip straight to template response generation.
5–6. The generated response goes through **content moderation again** (safe, harmless, unbiased check).
7. If it passes, show to user; if not, template response generation returns a canned reply (e.g. "Sorry, I am not trained to provide medical advice.").

**Architecture guidance / when it applies**
The takeaway for builders: an LLM product is not just the model. It is *model + input moderation + output moderation + template fallback*. Both moderation gates are separate components, and every failure path has a deterministic template answer rather than an error. Reuse this pattern (guard → model → guard → fallback) for any user-facing generative feature. The training pipeline (pre-train → SFT → RM → RLHF/PPO) is the canonical recipe for aligning a base model into an instruction-follower.

Diagram: https://assets.bytebytego.com/diagrams/0135-chat-gpt.jpeg

---

## 2. What is an AI agent

**What it is**
An AI agent is a software program that interacts with its environment, gathers data, and uses that data to achieve predetermined goals — choosing the best actions to meet those goals.

**How it works — core capabilities** (from the "How AI Agents Work" diagram, the agent sits at the center wired to):
- **Autonomous action** — acts without constant human intervention (but can keep a human in the loop for control / "Human Control").
- **Memory** — stores individual preferences (personalization) and knowledge. An LLM performs the information-processing and decision-making.
- **Perception / Access** — perceives and processes information available from its environment.
- **Reactivity** — responds to the environment.
- **Tools** — accessing the internet, using code interpreters, and making API calls (diagram groups tools as: API Calls, Access Internet, Interpret Code).
- **Delegation / collaboration** — can delegate tasks and collaborate with other agents or humans.

**Types of AI agents**
Learning agents, simple reflex agents, model-based reflex agents, goal-based agents, and utility-based agents.

**Architecture guidance / when it applies**
Three system architectures to choose from:
1. **Single Agent** — one agent as a personal assistant.
2. **Multi-Agent** — agents interacting collaboratively or competitively.
3. **Human-Machine** — agents interacting with humans to execute tasks more efficiently.

Choose Single for a bounded personal-assistant task; Multi-Agent when a problem decomposes into specialized cooperating roles; Human-Machine when human judgment must stay in the loop. Every agent design should account for the five capabilities (memory, perception, reactivity, tools, autonomy) — missing memory or tool access is what separates an "agent" from a plain chatbot.

Diagram: https://assets.bytebytego.com/diagrams/0412-what-is-an-ai-agent.png

---

## 3. Data pipelines overview

**What it is**
A data pipeline is the backbone for managing and processing data efficiently in modern systems. It runs through **5 predominant phases: Collect → Ingest → Store → Compute → Consume.**

**How it works — the 5 phases**
1. **Collect.** Acquire data from data stores, data streams, and applications — sourced remotely from devices, applications, or business systems.
2. **Ingest.** Load data into systems and organize it in event queues. (Diagram shows this stage as **Data Load + Event Queue** — ingestion is where a queue buffers incoming data.)
3. **Store.** Persist the organized data in data warehouses, data lakes, and data lakehouses, plus databases.
4. **Compute.** Aggregate, cleanse, and manipulate data to company standards — format conversion, compression, partitioning. Uses **both batch and stream processing** (diagram shows these as two parallel paths).
5. **Consume.** Make processed data available via analytics/visualization tools, operational data stores, decision engines, user-facing apps, dashboards, and downstream services. Diagram names four consumers: **Data Science, Business Intelligence, Self-Service Analytics, ML Services.**

**Architecture guidance / when it applies**
The efficiency and effectiveness of each phase determines overall success of data-driven operations. Build pipelines phase-by-phase; the Store phase choice (warehouse vs lake vs lakehouse — see concept 7) and the Compute choice (batch vs stream) are the two biggest architectural decisions. The Ingest event queue decouples producers from consumers, which is what lets Collect and Compute scale independently.

Diagram: https://assets.bytebytego.com/diagrams/0157-data-pipeline-overview.png

---

## 4. The open-source AI stack

**What it is**
A full open-source toolchain for building AI applications without proprietary spend — an evolving ecosystem that makes AI accessible to everyone. Organized as five layers.

**How it works — the five layers** (top to bottom in the diagram):
- **Frontend** — build AI UIs with **Next.js** and **Streamlit**; **Vercel** for deployment.
- **Embeddings and RAG libraries** — **Nomic, JinaAI, Cognita, LLMWare** for accurate search and RAG features. (Prose also mentions "Cognito"; diagram labels it Cognita.)
- **Backend and Model Access** — backend frameworks **FastAPI, Langchain, Netflix Metaflow**; model access via **Ollama** and **Huggingface**.
- **Data and Retrieval** — storage/retrieval with **Postgres, Milvus, Weaviate, PGVector, FAISS**.
- **Large Language Models** — open-source models that rival proprietary GPT/Claude on benchmarks: **Llama (3.3), Mistral, Qwen, Phi, Gemma (2)**.

**Architecture guidance / when it applies**
Use this as a shopping list for a fully OSS RAG/LLM app: pick one from each layer. A minimal RAG stack maps directly — Next.js/Streamlit UI → FastAPI + Langchain backend → PGVector/FAISS/Weaviate vector store → an embedding model (Nomic/JinaAI) → a local model via Ollama/Huggingface (Llama/Mistral/Qwen). Postgres+PGVector is the lowest-friction choice when you already run Postgres; FAISS/Milvus/Weaviate when you need a dedicated vector engine.

Diagram: https://assets.bytebytego.com/diagrams/0359-the-open-source-ai-stack.png

---

## 5. DeepSeek R1

**What it is**
A reasoning-focused AI model reportedly trained at remarkably low cost (~$6M for the final training run). Released **January 2025** as DeepSeek R1, it became the No. 1 downloaded free app on the Apple App Store.

**How it works**
Most models train via **supervised fine-tuning** — learning by mimicking large datasets of human-annotated examples, which has limits. DeepSeek R1 instead uses **Group Relative Policy Optimization (GRPO)**, a reinforcement-learning technique that improves reasoning efficiency by **comparing multiple candidate answers within the same context**.

Key facts:
- **Mixture-of-Experts (MoE)** architecture: **671B total parameters, only 37B activated per task** (selective parameter activation for resource optimization).
- Pre-trained on **14.8 trillion tokens across 52 languages**.
- Trained on **~2,000 Nvidia GPUs** — vs ChatGPT-4's reported ~25K GPUs over 90–100 days.
- **85–90% more cost-effective** than competitors.
- Excels at mathematics, coding, and reasoning.
- Released **open-source under the MIT license**.

**Architecture guidance / when it applies**
Two transferable ideas: (1) **MoE** — activate a small fraction of a huge parameter pool per token to get large-model quality at small-model inference cost; (2) **RL-based reasoning training (GRPO)** as an alternative to expensive human-annotated SFT. Reach for MoE when you need capacity without proportional inference cost, and consider RL-over-comparisons when annotation is the bottleneck.

Diagram: https://assets.bytebytego.com/diagrams/0164-deepseek.png

---

## 6. ChatGPT timeline — how we got here

**What it is**
A visual history showing ChatGPT is built on decades of research, not an overnight breakthrough.

**How it works — the eras**
- **1950s** — primitive rule-based models.
- **1980s** — machine learning picks up, used for classification, trained on small data ranges.
- **1990s–2000s** — neural networks imitate the brain for labeling/training. Three main types:
  - **CNN** (Convolutional Neural Network) — visual tasks.
  - **RNN** (Recurrent Neural Network) — natural-language tasks.
  - **GAN** (Generative Adversarial Network) — a generative model of two networks (Generative + Discriminative) that generates novel realistic images.
- **2017** — *"Attention is all you need"*: the transformer, foundation of generative AI. Greatly shortens training time via **parallelism**.
- **2018–now** — transformer progress enables models trained on massive data; human demonstration becomes learning content. AI writers produce articles, news, technical docs, and code, with major commercial value.

**Architecture guidance / when it applies**
Context, not a build spec. The load-bearing lesson: the transformer's parallelism (2017) is the inflection point that made large-scale training feasible — it's why every modern LLM (concepts 1, 5) is a transformer. Match architecture to task history: CNN for vision, RNN lineage for sequence, transformers when you can parallelize and have scale.

Diagram: https://assets.bytebytego.com/diagrams/0136-chatgpt-how-we-get-here.png

---

## 7. Key data terms

**What it is**
Vocabulary for the storage and organization layer of data systems (feeds the Store phase of concept 3).

**How it works — the terms**
- **Data Warehouse** — large, structured repository of integrated data from various sources; for complex querying and historical analysis.
- **Data Mart** — a more focused, department-specific subset of a warehouse for quick retrieval and analysis.
- **Data Lake** — a vast pool of raw, unstructured data stored in native format until needed.
- **Delta Lake** — an open-source storage layer bringing reliability and ACID transactions to data lakes, unifying batch and streaming processing.
- **Data Pipeline** — a process that moves and transforms data between systems, often to populate warehouses and lakes.
- **Data Mesh** — an architectural/organizational approach where data ownership and delivery are decentralized across domain-specific, cross-functional teams.

**Architecture guidance / when it applies**
Pick by data shape and access pattern: **Warehouse** for structured, query-heavy analytics; **Lake** for raw/unstructured data you'll process later; **Delta Lake / lakehouse** when you want lake flexibility plus ACID guarantees and unified batch+stream. **Data Mart** narrows a warehouse to one department. **Data Mesh** is org-level, not a storage tech — choose it when a central data team becomes the bottleneck and you want domain teams to own their data as products.

Diagram: https://assets.bytebytego.com/diagrams/0158-data-terms.png

---

## 8. 5 Pandas functions to merge data

**What it is**
Five production-grade Pandas functions for combining tables without Excel. (Note: `DataFrame.append` was deprecated in modern Pandas in favor of `pd.concat`, but the source lists it as one of the five.)

**How it works — the five functions**
- **Concat** — vertical *and* horizontal combination of two tables; quickly combine data from different shards. `pandas.concat([t1, t2])` stacks rows (e.g. Table A [100,101] + Table B [200,201] → all four rows).
- **Append** — add data to an existing table; useful in web crawlers, appending each newly crawled row. `t1.append(t2)`.
- **Merge** — horizontal combination *on keys*, like a database join. `t3.merge(t4)` joins two tables sharing a key column (e.g. join User Name and Balance tables on User ID). Use to combine data from different domains that share keys.
- **Join** — works like a database **outer join**. `t5.set_index('key').join(t6.set_index('key'))`. Diagram detail: unmatched keys produce **NaN** (User ID 102 "Joe" has no balance in the other table → Balance = NaN), confirming outer-join semantics.
- **Combine** — apply a **calculation while combining** two tables. Example uses `choose_smaller = lambda x, y: x if x.sum() < y.sum() else y` and `t7.combine(t8, choose_smaller)` to keep the smaller value per cell. Useful in data-cleansing processes.

**Architecture guidance / when it applies**
Decision guide: stacking rows/shards → **concat**; incrementally growing a table (crawler) → **append** (or `concat` in current Pandas); key-based inner-style join across domains → **merge**; index-based outer join where you want to preserve unmatched rows (NaN) → **join**; element-wise reconciliation with custom logic during cleansing → **combine**.

Diagram: https://assets.bytebytego.com/diagrams/0192-five-pandas.jpg

---

## Sources (8 files)

1. `how-does-chatgpt-work.md`
2. `what-is-an-ai-agent.md`
3. `data-pipelines-overview.md`
4. `the-open-source-ai-stack.md`
5. `deepseek-1-pager.md`
6. `chatgpt-timeline.md`
7. `key-data-terms.md`
8. `5-functions-to-merge-data-with-pandas.md`
