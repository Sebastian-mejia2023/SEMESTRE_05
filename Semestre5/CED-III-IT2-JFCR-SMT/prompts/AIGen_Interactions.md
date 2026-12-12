# Generative AI Interactions Log

**Project:** Sentiment analysis (positive vs. negative) on GoEmotions using Dense, RNN, LSTM and DistilBERT models
**Team:** Juan Felipe Castro Reyes · Sebastián Mejía Trujillo
**Tool:** Claude (Anthropic), claude.ai
**AI usage level:** 3 – Collaboration with GenAI

## Statement on the use of AI

Generative AI (Claude, by Anthropic) was used throughout this project as a tutoring and support tool. This file records the interactions in which it was used. It was also used to write this document, including the academic wording of its descriptions. All design decisions, code and final results were produced and verified by the team, and the prompts and their authorship were reviewed by both members.

---

## Interaction 01 – Assignment breakdown and concept review
**Date:** 2026-11-10
**Author:** Juan Felipe Castro Reyes

**Prompt:**
> Resúmeme qué nos pide esta tarea, qué tan compleja es y divídela en bloques de trabajo.
> Después guíame desde cero en los conceptos de ML que necesito: aprendizaje supervisado, división train/test,
> overfitting, baseline, métricas de evaluación y preprocesamiento de texto.

**Own content provided:** The assignment statement (PDF). Answers to concept-check questions
(e.g., why evaluating on training data does not prove generalization; why removing "not" as a
stopword would flip the sentiment of "this is not good").

**AI output (summary):** Work breakdown into 10 blocks with a schedule; explanations of the concepts
above with worked examples (confusion matrix, precision, recall, F1, Cohen's kappa).

**Our decisions / modifications:**
- Adjusted the schedule to 12 remaining days and to a 2-person team.
- Decided to keep negation words (not, no, never…) when removing stopwords; to be justified in the report.

---

## Interaction 02 – Repository setup
**Date:** 2026-11-10
**Author:** Juan Felipe Castro Reyes

**Prompt:**
> Ayúdame a crear la estructura inicial del proyecto siguiendo una organización estándar de proyectos de ML,
> haz un formato adecuado para el README y revisa si el .gitignore está completo. En inglés.

**Own content provided:** Required repository structure from the assignment statement;
screenshot of the GitHub "New repository" form.

**AI output (summary):** Shell commands to create the folder structure, README template,
and .gitignore additions.

**Our decisions / modifications:**
- Fixed the repository name: removed the `< >` placeholder symbols, which GitHub turned into dashes.
- Did not create empty `.ipynb` files (invalid JSON); notebooks will be created from Colab.
- Added `.gitkeep` files so Git tracks the empty folders.
- Added `.DS_Store` (macOS) and large model weights (`*.pt`, `*.bin`) to `.gitignore`,
  since DistilBERT weights (~250 MB) exceed GitHub's 100 MB file limit.

---

## Interaction 03 – Starting EDA in Google Colab
**Date:** 2026-11-12
**Author:** Juan Felipe Castro Reyes
**Context:** EDA/data-preparation tutoring session using the course's "EDA Tutor" prompt (CyED3_IT2_EDA_Tutor_Student_Guide).

**Prompt:**
> Empecemos a trabajar. Voy a abrir Google Colab para preparar los datos.

**AI response (verbatim):**
> Good. Before you write code, two practical points about Colab:
>
> 1. **Colab can't see the files on your Mac.** You have two ways to get them in:
>    - **Upload them** with the Files panel (folder icon on the left). Quick, but they're deleted every time the runtime resets.
>    - **Put them in Google Drive and mount it** (`drive.mount`). Takes a minute to set up, but the files stay between sessions. I'd recommend this, since you'll come back to this notebook several times before Nov 22.
>
>    Whichever you choose, upload the files exactly as they are in `data/raw/`; don't edit them.
> 2. **The notebook must end up in your repo** as `notebooks/01_eda.ipynb`. Colab saves to Drive by default, so when you finish a session, download it (File → Download → .ipynb) and commit it.
>
> Now, Stage 1. Once you have `train.tsv` open (in Colab or a text editor), look at the first few lines and tell me in your own words:
>
> **What does one row represent, and how is a comment with more than one emotion written in the file?**

**Own content provided:** Decision to use Google Colab for data preparation.

---

## Interaction 04 – Comparing Stage 1 answers
**Date:** 2026-11-12
**Author:** Juan Felipe Castro Reyes

**Prompt:**
> ¿Cuál es el siguiente paso? Estoy por terminar la primera etapa, ¿podemos comparar nuestras respuestas?

**AI response (verbatim):**
> Yes, let's compare. You go first, though: if I show you my answers first, you'll just check yours against mine instead of thinking it through, and your log won't show your own reasoning. I ran the same checks on my side, so I can tell you exactly where we agree or differ.
>
> Send me your answers to these Stage 1 points (short answers are fine, and paste the code output where it applies):
>
> 1. **One row:** what does one row represent, and what are its columns?
> 2. **Multiple emotions:** how is a comment with more than one emotion written, and what data type does pandas give that column?
> 3. **Label source:** where do the emotion names and the sentiment mapping come from, and how do you know ID `0` means the emotion you think it does?
> 4. **Loading:** what settings did you use in `read_csv`, and how did you check that the first comment wasn't read as a header?
> 5. **Checks:** row counts for each file, missing values, and the range of emotion IDs you found.
> 6. **Splits:** what role do you plan for the original `train`/`dev`/`test` files? (A proposal is enough. This is the decision I suggested confirming with your professor.)
>
> **Next step after this:** Stage 2, the sentiment rule. I'll give you hypothetical comments with different label combinations one at a time, and you'll decide whether each one is kept and with which sentiment, before writing any code.

**Own content provided:** Request to compare Stage 1 answers.

---

## Interaction 05 – Stage 1, Q1: what one row represents
**Date:** 2026-11-12
**Author:** Juan Felipe Castro Reyes

**Prompt:**
> Respondamos las preguntas, una por una.
>
> 1. En este caso, una fila describe una conversación o una reacción que viene de un usuario.

**AI response (verbatim):**
> You're partly there, but "conversation" is the part to fix.
>
> **What's right:** a row comes from one user and is a reaction of sorts, since it's a reply on Reddit.
>
> **What to correct:** a row is **not a conversation**. It's **one single comment**, cut off from its thread. You don't get the post it answered or the replies it got. That matters for your report: the model only ever sees that isolated comment, so irony or references to earlier messages are often impossible to interpret. That's a real limitation worth writing down.
>
> **What's missing:** you didn't name the columns, and "describes" stays vague. A precise answer says what's *in* the row. Look at the first line of `train.tsv` again:
>
> `My favourite food is anything I didn't have to cook myself.	27	eebbqej`
>
> **Rewrite your answer as one sentence that names the three columns and says what each one holds.** Hint: one is text, one is a number (or numbers), and one looks like a random code. What is that code for?

**Own content provided:** Answer to Stage 1 Q1.

---

## Interaction 06 – Stage 1, Q1 (revised answer)
**Date:** 2026-11-12
**Author:** Juan Felipe Castro Reyes

**Prompt:**
> Tienes razón, voy a escribir otra vez mi respuesta: una sola fila describe un comentario, mensaje o reacción de un usuario de Reddit.

**AI response (verbatim):**
> Better: "a single comment" is the key correction, and it's right.
>
> Two things still to tighten:
>
> 1. **Pick one word.** "comment, message or reaction" sounds like you're not sure what it is. In a report, three options for one thing look imprecise. It's a **comment**; that's the term the dataset paper uses.
> 2. **The columns are still missing.** That's the half of the question that affects your code, since you'll need to give them names when you load the file. Fill in the blanks:
>
>    > One row is one Reddit comment, stored in three tab-separated columns: **(1)** ______, **(2)** ______, and **(3)** ______.
>
>    Hint for (3): look at `eebbqej`. If two rows had the same text, how would you tell them apart?

**Own content provided:** Revised answer to Stage 1 Q1.

---

## Interaction 07 – Stage 1, Q1 closed; Q2: multi-label encoding
**Date:** 2026-11-12
**Author:** Juan Felipe Castro Reyes

**Prompt:**
> Siguiente.

**AI response (verbatim):**
> OK, moving on. I'll close Q1 for you so it doesn't block you, but note that the column part below is my answer, not yours:
>
> > One row is one Reddit comment, stored in three tab-separated columns: **(1) the comment text**, **(2) the emotion ID(s)**, and **(3) the comment ID**, a unique code that identifies the comment.
>
> The comment ID is what you'll use later for **traceability** (knowing which original comment ended up in your sample) and for checking that no comment lands in both train and test.
>
> **Q2: multiple emotions.** In Colab, run this check:
>
> - Load `train.tsv` and print rows whose label column contains a comma.
>
> Then tell me:
> 1. How is a comment with several emotions written in that column? (Copy one real example.)
> 2. What **data type** does pandas give that column (`df.dtypes`)? Why does that type matter when you later want to check *every* label of a comment, not just the first?

**Own content provided:** "Next" (answers to Q1–Q2 were being written in a separate Markdown file).

---

## Interaction 08 – Skipping questions: checking in
**Date:** 2026-11-12
**Author:** Juan Felipe Castro Reyes

**Prompt:**
> Siguiente.

**AI response (verbatim):**
> I'll be straight with you before skipping again: if I answer Q2 too, then Q1 and Q2 will both be my answers, and your log will show the AI doing Stage 1 while you said "Next." The course's GenAI level 3 requires the log to show **your own content** and that you critiqued and adjusted the AI's output, and your professor will read that file. It also means you'll have to explain at the presentation decisions you didn't make.
>
> So, what's blocking you? Pick whichever fits:
>
> - **A. I haven't loaded the data in Colab yet / don't know how.** Fine. I'll explain `pd.read_csv` for a tab-separated file with no header from zero, with an example on different data, and you apply it to `train.tsv`.
> - **B. I loaded it but don't know how to find the rows with commas.** I'll give you a hint about filtering text columns in pandas.
> - **C. I'm short on time today.** Then let's adjust the pace. I'll ask fewer, bigger questions, and you answer each one in a line, even with a guess. A wrong guess still counts as your reasoning, and I'll correct it.
>
> Which one is it?

**Own content provided:** "Next" (student note: I was writing my answers to Q1–Q2 in a separate Markdown file, not skipping; the AI misread this).

---

## Interaction 09 – Locating the student's answer file
**Date:** 2026-11-12
**Author:** Juan Felipe Castro Reyes

**Prompt:**
> Lo estoy respondiendo en el documento .md, ¿puedes revisarlo otra vez por favor? Estoy documentando todo ahí.

**AI response (verbatim):**
> My mistake: I read your "Next" as skipping, when you were writing your answers in a separate file. I've corrected the notes on Interactions 07 and 08 in the log so they don't say you skipped.
>
> I can't find your answers yet, though. In the project folder, the only Markdown file changed today is `prompts/AIGen_Interactions.md`, and it only has my log entries. Probably either:
> - the file is still **unsaved** in your editor (save with Cmd+S), or
> - it's **somewhere else** (Colab text cells, Google Drive, Notion, or another folder on your Mac).
>
> Tell me the file name and where it is, and I'll review your Q1 and Q2 answers. Tip: put your answers in `logs/experiment_notes.md`. It's in the repo, it's empty now, and decision notes fit there.

**Own content provided:** Student was writing Stage 1 answers in a separate Markdown file.

---

## Interaction 10 – Change of DistilBERT's output layer: softmax → sigmoid
**Date:** 2026-11-26 17:28
**Author:** Juan Felipe Castro Reyes
**Commit:** `Switch DistilBERT output layer from softmax to sigmoid`

**Prompt:**
> La profesora nos pidió cambiar la salida de DistilBERT a 1 neurona con sigmoid en vez de 2 con softmax. Antes de cambiar el código quiero entenderlo:
>
> 1. ¿Cuál es la diferencia entre usar softmax con 2 neuronas y sigmoid con 1?
> 2. ¿Por qué con sigmoid se usa `BCEWithLogitsLoss`?
> 3. ¿Cómo hago para que el `Trainer` use esa pérdida?
> 4. ¿Qué tengo que cambiar en las etiquetas?
>
> Dame un ejemplo sencillo, que no sea de nuestro proyecto, y yo lo adapto. También quiero dejar el notebook listo para correrlo con 3 semillas.

**Result in the repository:** A custom `BinaryTrainer` was implemented, labels were converted to `float` tensors of shape `(N, 1)`, the notebook was prepared to run three seeds, and the change was documented in `model_design.md` and in the project log.

---

## Interaction 11 – Error analysis notebook (Dense, RNN, LSTM)
**Date:** 2026-11-26 17:34
**Author:** Sebastián Mejía Trujillo
**Commit:** `Add error analysis notebook for Dense, RNN and LSTM`

**Prompt:**
> Quiero hacer un análisis de errores de los modelos Dense, RNN y LSTM.
>
> 1. ¿Cómo leo una matriz de confusión?
> 2. ¿Cómo encuentro los comentarios que fallan los tres modelos?
> 3. ¿Qué errores son comunes en análisis de sentimiento?
>
> Ayúdame a organizar el notebook por secciones y yo escribo el código.

**Result in the repository:** Notebook 05 was developed; it retrains the tuned models, presents their confusion matrices, identifies the comments misclassified by all three models, and quantifies recurrent error patterns (negation, short texts and irony).

---

## Interaction 12 – Plotting helpers in `src/visualize.py`
**Date:** 2026-11-27 11:16
**Author:** Juan Felipe Castro Reyes
**Commit:** `Add plotting helpers to src/visualize.py`

**Prompt:**
> Tengo código de gráficas repetido en varios notebooks y quiero pasarlo a `src/visualize.py`.
>
> 1. ¿Qué gráficas vale la pena convertir en funciones?
> 2. ¿Qué parámetros debería recibir cada función?
> 3. ¿Cómo importo ese archivo desde un notebook?
>
> Muéstrame un ejemplo de una función sencilla y yo hago las demás.

**Result in the repository:** Reusable functions were created for class balance, comment length distribution, learning curves, model comparison and confusion matrices.

---

## Interaction 13 – Error analysis and limitations section of the report
**Date:** 2026-11-27 11:38
**Author:** Sebastián Mejía Trujillo
**Commit:** `Add error analysis and limitations section for the report`

**Prompt:**
> Tenemos que escribir la sección de análisis de errores y limitaciones del informe.
>
> 1. ¿Cómo organizo esta sección?
> 2. ¿Cuántos ejemplos de errores debería mostrar?
> 3. ¿Cuál es la diferencia entre una limitación del modelo y una de los datos?
>
> Cuando tengamos el borrador, revísalo y dinos qué hay que mejorar.

**Result in the repository:** The error analysis and limitations section of the report was written, supported by the confusion matrices and error patterns obtained in Notebook 05.

---

## Interaction 14 – Discussion: models in relation to automata and Turing machines
**Date:** 2026-11-27 15:00
**Author:** Juan Felipe Castro Reyes
**Commit:** `Add Turing Machine discussion for the report`

**Prompt:**
> Tengo que relacionar los 4 modelos con los autómatas y las máquinas de Turing que vimos en clase.
>
> 1. ¿Qué modelo se parece más a un autómata finito y por qué?
> 2. ¿Se puede comparar el estado oculto de una RNN con el estado de un autómata?
> 3. ¿Qué agrega la memoria de la LSTM?
> 4. ¿Dónde entra la idea de computabilidad?
>
> Corrígeme si alguna comparación que haga está mal.

**Result in the repository:** A report section was written relating the four models to automata and Turing machines in terms of memory, sequential reading of the input and computability.

---

## Interaction 15 – Introduction, dataset, preprocessing and EDA sections of the report
**Date:** 2026-11-27 15:26
**Author:** Sebastián Mejía Trujillo
**Commit:** `Add introduction, dataset, preprocessing and EDA sections for the report`

**Prompt:**
> Vamos a escribir la introducción, el dataset, el preprocesamiento y el EDA del informe.
>
> 1. ¿Qué debe tener la introducción?
> 2. ¿Qué datos del dataset hay que mencionar sí o sí?
> 3. ¿Cómo explico por qué hicimos cada paso del preprocesamiento?
> 4. ¿Cómo conecto lo que encontramos en el EDA con las decisiones que tomamos?
>
> Danos un esquema de cada sección y nosotros la redactamos.

**Result in the repository:** The introduction, dataset, preprocessing and exploratory data analysis (EDA) sections of the report were written, using the figures generated with `src/visualize.py`.

---

## Interaction 16 – DistilBERT sigmoid results (three seeds)
**Date:** 2026-11-27 19:58
**Author:** Juan Felipe Castro Reyes
**Commit:** `Add DistilBERT sigmoid results for three seeds`

**Prompt:**
> Ya corrí DistilBERT con sigmoid con 3 semillas: 0.858 ± 0.016 de accuracy y kappa de 0.72.
>
> 1. ¿Cómo se reporta un resultado con media y desviación estándar?
> 2. ¿Qué significa un kappa de 0.72?
> 3. ¿Una desviación de 0.016 es mucha o poca?
> 4. ¿Cómo guardo estos resultados en un JSON?
>
> Revisa mis observaciones y dime si alguna conclusión no se sostiene con los números.

**Result in the repository:** Notebook 04 was updated with its outputs and observations (accuracy of 0.858 ± 0.016 and Cohen's κ of 0.72), the per-seed and summary metrics were stored in `distilbert_seeds.json`, and the project log was updated.

---

## Interaction 17 – Models, results, comparison and conclusions sections of the report
**Date:** 2026-11-27 21:20
**Author:** Juan Felipe Castro Reyes
**Commit:** `Add models, results, comparison and conclusions sections for the report`

**Prompt:**
> Me faltan las secciones de modelos, resultados, comparación y conclusiones del informe.
>
> 1. ¿Cuánto detalle de cada modelo debo poner?
> 2. ¿Cómo presento los resultados de los 4 modelos en una tabla?
> 3. Además de la accuracy, ¿cómo comparo la complejidad y la interpretabilidad?
> 4. ¿Cómo escribo conclusiones sin repetir los resultados?
>
> Dame un esquema y después revisa mi borrador.

**Result in the repository:** The models, results, comparison (including computational complexity and interpretability), conclusions and references sections of the report were written.
