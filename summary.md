# Project Summary: Screenshot Backend

This is a Python FastAPI-based backend designed to process course screenshots and transcripts, extract educational content, generate questions (including numerical ones), and quiz users using an adaptive spaced-repetition algorithm with support for token tracking.

---

## 1. Project Requirements Mapping

| ID | Requirement | Implementation Strategy |
|---|---|---|
| **0** | Create course categories | API endpoints to manage categories. Stored in `categories` table. |
| **1 / 1.1** | Extract data from screenshot / transcript + images | FastAPI upload endpoint accepting images/text. Use ChatGPT (e.g., `gpt-4o`) to parse text/images, extract concepts, and generate questions. Parameter `day` tracks the syllabus day. |
| **2** | Ask questions next day / on start button | Session endpoints (`/start`, `/next-question`). The scheduler pulls relevant questions based on spaced repetition rules. |
| **3** | Answer validation & scoring via LLM | User submits answers. Backend queries ChatGPT to compare the user's answer against the expected answer, providing validation (correct/incorrect) and a score. |
| **3.3** | Wrong answer loop | Question is marked for immediate re-learning. It will be repeated until answered correctly. |
| **3.4** | Question repetition & spacing | Spaced repetition scheduler. Shuffles ideas. Repeats correct questions at least 2 times per week. Can jump 1-5 days for next review. |
| **3.5** | Score per category table | A stats table tracking total asked vs correct answers per user per category. |
| **3.6** | Question history | Audit log/history table of all question attempts. |
| **4 / 5** | Continuous audio-based questioning | Session state tracks whether the session is active. Mobile client calls `/next-question` continuously until the session is stopped. Can start/stop multiple times a day. |
| **6 / 6.6 / 6.7** | Numerical Questions & Printer support | A single frontier model call generates a numerical question and its answer copy based on the ingested day's materials. Stored in the DB and returned in a format suitable for printing on a 58mm thermal printer. |
| **7** | Phone & Password Login | JWT-based authentication. User signup and login using phone number and hashed password. |
| **8** | API Data Delivery | Standard REST API using FastAPI. |
| **Key** | Keep tabs on token usage & cost | Database logging of every OpenAI API invocation (input tokens, output tokens, estimated cost, and remaining limits). |

---

## 2. API Specifications

### Authentication
* `POST /api/v1/auth/register`
  * **Description**: Register a new user.
  * **Request**: `phone_number` (string), `password` (string).
  * **Response**: `201 Created` with user details (excluding password).
* `POST /api/v1/auth/login`
  * **Description**: Authenticate user and return JWT.
  * **Request**: `phone_number` (string), `password` (string).
  * **Response**: JWT access token.

### Course Categories
* `GET /api/v1/categories`
  * **Description**: List all course categories.
  * **Response**: List of categories.
* `POST /api/v1/categories`
  * **Description**: Create a new category.
  * **Request**: `name` (string).
  * **Response**: Created category object.

### Data Ingestion
* `POST /api/v1/ingest/screenshot`
  * **Description**: Upload screenshot(s) and extract data via ChatGPT.
  * **Request**: `multipart/form-data` with `category_id` (int), `day` (int), and file list.
  * **Response**: Extracted concepts and generated questions.
* `POST /api/v1/ingest/transcript`
  * **Description**: Upload Udemy transcript + optional images and extract data.
  * **Request**: `multipart/form-data` with `category_id` (int), `day` (int), `transcript` (string), and optional file list.
  * **Response**: Extracted concepts and generated questions.

### Question Sessions
* `POST /api/v1/sessions/start`
  * **Description**: Start/resume a questioning session.
  * **Response**: Session state and first question.
* `POST /api/v1/sessions/stop`
  * **Description**: Stop/pause the active questioning session.
  * **Response**: Session state.
* `GET /api/v1/sessions/next-question`
  * **Description**: Fetch the next question for the active session according to spaced repetition and wrong-answer retry rules.
  * **Response**: Question text, ID, is_numerical indicator.
* `POST /api/v1/sessions/answer`
  * **Description**: Submit user's answer (converted to text on Android). Backend uses ChatGPT to validate and score it.
  * **Request**: `question_id` (int), `answer_text` (string).
  * **Response**: Validation result (`correct: boolean`), `score` (int, 0-100), `explanation` (string).

### Numerical Questions & Thermal Printer
* `POST /api/v1/numerical/generate`
  * **Description**: Generate a numerical question and its answer copy based on the category and day's materials in a single LLM call.
  * **Request**: `category_id` (int), `day` (int).
  * **Response**: Numerical question, answer copy, and raw text formatted for a 58mm printer.
* `GET /api/v1/numerical/latest`
  * **Description**: Get the latest numerical question for a user/category to print.
  * **Response**: Question text formatted for printing.

### Token Tracking & Usage
* `GET /api/v1/tokens/usage`
  * **Description**: Fetch aggregated token usage statistics (input/output counts, estimated cost) and remaining budget.
  * **Response**: Total input/output tokens, cost, remaining balance, and daily/monthly logs.

---

## 3. Database Schema (SQLite)

We will use SQLite with SQLAlchemy/SQLModel for relational storage.

### `users`
* `id`: INTEGER (PK)
* `phone_number`: VARCHAR (Unique, Indexed)
* `password_hash`: VARCHAR
* `created_at`: DATETIME

### `categories`
* `id`: INTEGER (PK)
* `name`: VARCHAR (Unique)
* `created_at`: DATETIME

### `concepts`
* `id`: INTEGER (PK)
* `category_id`: INTEGER (FK -> categories)
* `day_number`: INTEGER
* `title`: VARCHAR
* `description`: TEXT
* `created_at`: DATETIME

### `questions`
* `id`: INTEGER (PK)
* `concept_id`: INTEGER (FK -> concepts)
* `category_id`: INTEGER (FK -> categories)
* `question_text`: TEXT
* `expected_answer`: TEXT
* `is_numerical`: BOOLEAN
* `day_number`: INTEGER
* `created_at`: DATETIME

### `numerical_questions`
* `id`: INTEGER (PK)
* `category_id`: INTEGER (FK -> categories)
* `day_number`: INTEGER
* `question_text`: TEXT
* `answer_copy`: TEXT
* `printer_format`: TEXT (Plain text formatted to fit 32 characters per line for 58mm printer)
* `created_at`: DATETIME

### `spaced_repetition_states`
* `id`: INTEGER (PK)
* `user_id`: INTEGER (FK -> users)
* `question_id`: INTEGER (FK -> questions)
* `consecutive_correct`: INTEGER (Default 0)
* `last_asked_at`: DATETIME
* `next_ask_at`: DATETIME
* `wrong_count`: INTEGER (Default 0)
* `status`: VARCHAR (e.g., 'LEARNING', 'REVIEW', 'MASTERED')

### `question_history`
* `id`: INTEGER (PK)
* `user_id`: INTEGER (FK -> users)
* `question_id`: INTEGER (FK -> questions)
* `user_answer`: TEXT
* `is_correct`: BOOLEAN
* `score`: INTEGER (0-100)
* `gpt_explanation`: TEXT
* `answered_at`: DATETIME

### `user_category_scores`
* `id`: INTEGER (PK)
* `user_id`: INTEGER (FK -> users)
* `category_id`: INTEGER (FK -> categories)
* `total_asked`: INTEGER (Default 0)
* `total_correct`: INTEGER (Default 0)
* `overall_score`: FLOAT (e.g., accuracy percentage)
* `updated_at`: DATETIME

### `token_logs`
* `id`: INTEGER (PK)
* `api_endpoint`: VARCHAR
* `model`: VARCHAR
* `input_tokens`: INTEGER
* `output_tokens`: INTEGER
* `cost`: FLOAT (calculated based on model pricing, e.g., $0.15/1M input, $0.60/1M output for gpt-4o-mini)
* `created_at`: DATETIME

### `sessions`
* `id`: INTEGER (PK)
* `user_id`: INTEGER (FK -> users)
* `is_active`: BOOLEAN
* `started_at`: DATETIME
* `ended_at`: DATETIME

---

## 4. Algorithms and Workflows

### 4.1 Spaced Repetition Scheduling (Requirements 3.3 & 3.4)
When a user requests the next question:
1. **Wrong Answer Queue**: First priority is given to questions in the user's current session that were answered incorrectly. These must be repeated until answered correctly.
2. **Correct Answer Scheduling**:
   * When answered correctly for the first time, schedule for review in `random_interval(1, 5) days`.
   * To satisfy "repeat correct answered question at least 2 times in same week", if a question is answered correctly, it is flagged to be asked at least once more within 7 days.
3. **Shuffling & Variety**:
   * Gather a pool of candidate questions (due for review + new questions from the active day's syllabus).
   * Shuffle the candidates before serving to ensure variety.
   * Can ask previously answered questions next time too.

### 4.2 LLM Prompts & Responses
* **Data Extraction Prompt**: Extract key concepts and generate 3-5 factual questions (with expected answers) per concept.
* **Validation Prompt**: Evaluate if the user's answer (which is STT-transcribed text) matches the semantic meaning of the expected answer. Return `correct` (true/false), `score` (0-100), and a brief `explanation` of why it's correct/incorrect.
* **Numerical Prompt**: Generate one complex numerical problem and its answer sheet based on the source text in a single model call. Format the question to be printed on a 58mm thermal printer (max 32 characters per line, plain ASCII).

### 4.3 Token & Cost Tracking
* Establish a token tracking logger that intercepts OpenAI client calls.
* Current Pricing Rates (Configurable in `config.py`):
  * **gpt-4o-mini**: Input: $0.15 / 1M tokens, Output: $0.60 / 1M tokens.
  * **gpt-4o**: Input: $2.50 / 1M tokens, Output: $10.00 / 1M tokens.
* Backend maintains a remaining token budget (e.g., $10.00 monthly threshold) and throws an error if the budget is exceeded.
