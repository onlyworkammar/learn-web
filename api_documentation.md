# Screenshot Backend: API Endpoints Documentation

All routes are prefixed with `/api/v1` by default.

---

## Table of Contents
1. [Authentication (`/auth`)](#1-authentication-auth)
2. [Categories (`/categories`)](#2-categories-categories)
3. [Ingestion (`/ingest`)](#3-ingestion-ingest)
4. [Sessions & Questioning (`/sessions`)](#4-sessions--questioning-sessions)
5. [Numerical Questions (`/numerical`)](#5-numerical-questions-numerical)
6. [Token & Cost Tracking (`/tokens`)](#6-token--cost-tracking-tokens)
7. [Screenshot (`/screenshot`)](#7-screenshot-screenshot)

---

## 1. Authentication (`/auth`)

These endpoints manage user registration, login, and JWT generation.

### Register User
* **Endpoint:** `POST /api/v1/auth/register`
* **Authentication:** None
* **Request Body (JSON):**
  ```json
  {
    "phone_number": "string (unique)",
    "password": "string (min_length: 6)"
  }
  ```
* **Response (201 Created):**
  ```json
  {
    "id": 1,
    "phone_number": "+1234567890",
    "created_at": "2026-06-13T16:00:00Z"
  }
  ```

### Login User
* **Endpoint:** `POST /api/v1/auth/login`
* **Authentication:** None
* **Request Body (JSON):**
  ```json
  {
    "phone_number": "+1234567890",
    "password": "yourpassword"
  }
  ```
* **Response (200 OK):**
  ```json
  {
    "access_token": "eyJhbGciOiJIUzI1NiIsIn...",
    "token_type": "bearer"
  }
  ```

---

## 2. Categories (`/categories`)

Manage course categories to catalog materials.

### List Categories
* **Endpoint:** `GET /api/v1/categories/`
* **Headers:** `Authorization: Bearer <access_token>`
* **Response (200 OK):**
  ```json
  [
    {
      "id": 1,
      "name": "Database Systems",
      "created_at": "2026-06-13T16:05:00Z"
    }
  ]
  ```

### Create Category
* **Endpoint:** `POST /api/v1/categories/`
* **Headers:** `Authorization: Bearer <access_token>`
* **Request Body (JSON):**
  ```json
  {
    "name": "Database Systems"
  }
  ```
* **Response (201 Created):**
  ```json
  {
    "id": 1,
    "name": "Database Systems",
    "created_at": "2026-06-13T16:05:00Z"
  }
  ```

---

## 3. Ingestion (`/ingest`)

Endpoints for parsing course transcript material or course screenshots.

### Ingest Screenshots
Extract concepts & questions directly from one or more uploaded screenshots.
* **Endpoint:** `POST /api/v1/ingest/screenshot`
* **Headers:** `Authorization: Bearer <access_token>`
* **Request Body (Multipart Form-Data):**
  * `category_id` (Integer, Form field)
  * `day` (Integer, Form field)
  * `files` (Files list, e.g. PNG/JPEG/WEBP images)
  * `comments` (String, Form field, optional)
* **Response (201 Created):**
  ```json
  {
    "category_id": 1,
    "day_number": 3,
    "concepts_count": 1,
    "questions_count": 2,
    "extracted_concepts": [
      {
        "concept_id": 4,
        "title": "B-Tree Indexes",
        "description": "Explaining node size, fanout, and lookup complexity.",
        "questions": [
          {
            "question_text": "What is the primary search complexity of a B-Tree search?",
            "expected_answer": "O(log N) lookup complexity."
          }
        ]
      }
    ]
  }
  ```

### Ingest Transcript
Extract concepts & questions from a Udemy transcript, with optional supporting screenshots.
* **Endpoint:** `POST /api/v1/ingest/transcript`
* **Headers:** `Authorization: Bearer <access_token>`
* **Request Body (Multipart Form-Data):**
  * `category_id` (Integer, Form field)
  * `day` (Integer, Form field)
  * `transcript` (String, Form field)
  * `files` (Files list, optional)
  * `comments` (String, Form field, optional)
* **Response (201 Created):** Same format as Ingest Screenshots.

### List Ingested Materials
* **Endpoint:** `GET /api/v1/ingest/`
* **Headers:** `Authorization: Bearer <access_token>`
* **Query Parameters:**
  * `category_id` (Integer, optional)
  * `day` (Integer, optional)
  * `start_date` (Datetime, ISO string, optional)
  * `end_date` (Datetime, ISO string, optional)
  * `order` (String: `"asc"` or `"desc"`, default `"desc"`)
* **Response (200 OK):**
  ```json
  [
    {
      "id": 1,
      "category_id": 1,
      "day_number": 3,
      "title": "B-Tree Indexes",
      "description": "Explaining node size, fanout, and lookup complexity.",
      "comments": "Some custom comments",
      "created_at": "2026-06-13T16:05:00Z",
      "category": {
        "id": 1,
        "name": "Database Systems",
        "created_at": "2026-06-13T16:00:00Z"
      },
      "questions": [
        {
          "id": 5,
          "question_text": "What is the primary search complexity of a B-Tree search?",
          "expected_answer": "O(log N) lookup complexity.",
          "is_numerical": false,
          "day_number": 3,
          "created_at": "2026-06-13T16:05:00Z"
        }
      ],
      "images": [
        {
          "id": 1,
          "image_path": "/Users/.../uploads/concepts/1/1770854400000_0.png",
          "image_url": "/api/v1/ingest/concepts/images/1"
        }
      ]
    }
  ]
  ```

### Delete Concept
* **Endpoint:** `DELETE /api/v1/ingest/concepts/{concept_id}`
* **Headers:** `Authorization: Bearer <access_token>`
* **Response (204 No Content):** Empty

### Delete Category Data for Day
Delete all concepts, questions, logs, and numerical questions ingested under a category on a specific day.
* **Endpoint:** `DELETE /api/v1/ingest/category/{category_id}/day/{day}`
* **Headers:** `Authorization: Bearer <access_token>`
* **Response (204 No Content):** Empty

### Upload Concept Images
Upload one or more supporting images for a concept. Images are automatically scaled to exactly 384 pixels width (preserving aspect ratio) to optimize them for 58mm printer pages.
* **Endpoint:** `POST /api/v1/ingest/concepts/{concept_id}/images`
* **Headers:** `Authorization: Bearer <access_token>`
* **Request Body (Multipart Form-Data):**
  * `files`: (List of Files) One or more image files.
* **Response (201 Created):**
  ```json
  [
    {
      "id": 1,
      "image_path": "/Users/.../uploads/concepts/1/1770854400000_0.png",
      "image_url": "/api/v1/ingest/concepts/images/1"
    }
  ]
  ```

### Serve Concept Image
Retrieve and view a specific concept image. This endpoint is public for print client compatibility.
* **Endpoint:** `GET /api/v1/ingest/concepts/images/{image_id}`
* **Response (200 OK):** Serves the image file as `image/png`.
* **Errors:**
  * `404 Not Found` if the image ID does not exist or the file was deleted.

---

## 4. Sessions & Questioning (`/sessions`)

Manage your revision/study sessions and submit answers.

### Start Session
Starts a new active study session for the current user and deactivates any existing sessions.
* **Endpoint:** `POST /api/v1/sessions/start`
* **Headers:** `Authorization: Bearer <access_token>`
* **Response (200 OK):**
  ```json
  {
    "id": 12,
    "user_id": 1,
    "is_active": true,
    "started_at": "2026-06-13T18:10:00Z"
  }
  ```

### Stop Session
Stops the current active session.
* **Endpoint:** `POST /api/v1/sessions/stop`
* **Headers:** `Authorization: Bearer <access_token>`
* **Response (200 OK):**
  ```json
  {
    "message": "Session stopped successfully",
    "session_id": 12
  }
  ```

### Get Next Question
Pulls the next scheduled question based on the spaced repetition algorithm (active session required).
* **Endpoint:** `GET /api/v1/sessions/next-question`
* **Headers:** `Authorization: Bearer <access_token>`
* **Query Parameters:**
  * `category_id` (Integer, optional): Optional category ID to filter selection specifically to that course category. If omitted (default), questions from any/all categories are selected.
* **Response (200 OK):**
  ```json
  {
    "id": 5,
    "concept_id": 4,
    "category_id": 1,
    "question_text": "What is the primary search complexity of a B-Tree search?",
    "is_numerical": false,
    "day_number": 3,
    "images": [
      {
        "id": 1,
        "image_path": "/Users/.../uploads/concepts/4/image.png",
        "image_url": "/api/v1/ingest/concepts/images/1"
      }
    ]
  }
  ```

### Submit & Validate Answer
Submits user's answer for LLM evaluation, updates spaced repetition parameters, and logs history.
* **Endpoint:** `POST /api/v1/sessions/answer`
* **Headers:** `Authorization: Bearer <access_token>`
* **Request Body (JSON):**
  ```json
  {
    "question_id": 5,
    "answer_text": "It takes logarithmic time, specifically O(log N)."
  }
  ```
* **Response (200 OK):**
  ```json
  {
    "question_id": 5,
    "user_answer": "It takes logarithmic time, specifically O(log N).",
    "expected_answer": "O(log N) lookup complexity.",
    "is_correct": true,
    "score": 5,
    "explanation": "Excellent! The user correctly identified that it is logarithmic O(log N) lookup complexity.",
    "images": [
      {
        "id": 1,
        "image_path": "/Users/.../uploads/concepts/4/image.png",
        "image_url": "/api/v1/ingest/concepts/images/1"
      }
    ]
  }
  ```

### Get Revision History
Retrieve attempt history of all questions answered by the current user. Supports pagination and filtering by category, correctness (right/wrong), and date ranges.
* **Endpoint:** `GET /api/v1/sessions/history`
* **Headers:** `Authorization: Bearer <access_token>`
* **Query Parameters:**
  * `limit` (Integer, default `20`): Pagination limit (max 100).
  * `offset` (Integer, default `0`): Pagination offset.
  * `category_id` (Integer, optional): Filter by course category ID.
  * `is_correct` (Boolean, optional): Filter by correctness (`true` for correct/right answers, `false` for wrong answers).
  * `start_date` (Datetime ISO, optional): Filter attempts starting from this timestamp (e.g. `2026-06-13T00:00:00Z`).
  * `end_date` (Datetime ISO, optional): Filter attempts up to this timestamp.
* **Response (200 OK):**
  ```json
  [
    {
      "id": 1,
      "user_id": 1,
      "question_id": 5,
      "user_answer": "It takes logarithmic time, specifically O(log N).",
      "is_correct": true,
      "score": 95,
      "gpt_explanation": "Excellent! The user correctly identified that it is logarithmic O(log N) lookup complexity.",
      "answered_at": "2026-06-13T19:30:00Z",
      "question": {
        "id": 5,
        "concept_id": 4,
        "category_id": 1,
        "question_text": "What is the primary search complexity of a B-Tree search?",
        "expected_answer": "O(log N) lookup complexity.",
        "is_numerical": false,
        "day_number": 3,
        "images": [
          {
            "id": 1,
            "image_path": "/Users/.../uploads/concepts/4/image.png",
            "image_url": "/api/v1/ingest/concepts/images/1"
          }
        ]
      }
    }
  ]
  ```

---

## 5. Numerical Questions (`/numerical`)

Endpoints for managing and generating math-heavy numerical questions based on course context.

### Generate Numerical Question
* **Endpoint:** `POST /api/v1/numerical/generate`
* **Headers:** `Authorization: Bearer <access_token>`
* **Request Body (JSON):**
  ```json
  {
    "category_id": 1,
    "day": 3
  }
  ```
  
> [!NOTE]
> If the requested `day` has no concepts ingested in the specified category, the endpoint automatically falls back to the latest available day (largest day number containing concepts for that category). If the category has no concepts ingested at all, an HTTP 400 Bad Request is returned.

* **Response (201 Created):**
  ```json
  {
    "id": 1,
    "category_id": 1,
    "day_number": 3,
    "question_text": "Assuming a block size of 4096 bytes and index record size of 128 bytes, what is the maximum fanout?",
    "answer_copy": "32",
    "printer_format": "Calculate block fanout: Block size / record size = 4096 / 128 = 32.",
    "created_at": "2026-06-13T19:30:00Z"
  }
  ```

### Get Latest Numerical Question
* **Endpoint:** `GET /api/v1/numerical/latest`
* **Headers:** `Authorization: Bearer <access_token>`
* **Query Parameters:**
  * `category_id` (Integer, optional): Optional category ID to filter the selection. If omitted (default), the latest generated numerical question overall is returned.
* **Response (200 OK):** Same format as Generate Numerical Question.

---

## 6. Token & Cost Tracking (`/tokens`)

Track OpenAI API token consumption and costs relative to a configured limit.

### Get Token Usage Summary
* **Endpoint:** `GET /api/v1/tokens/usage`
* **Headers:** `Authorization: Bearer <access_token>`
* **Response (200 OK):**
  ```json
  {
    "total_input_tokens": 12450,
    "total_output_tokens": 4210,
    "total_cost_usd": 0.0043915,
    "max_budget_usd": 10.0,
    "remaining_budget_usd": 9.9956085,
    "logs": [
      {
        "id": 8,
        "api_endpoint": "/api/v1/ingest/screenshot",
        "model": "gpt-4o-mini",
        "input_tokens": 2045,
        "output_tokens": 420,
        "cost": 0.00055875,
        "created_at": "2026-06-13T16:05:00Z"
      }
    ]
  }
  ```

### Clear Token Logs
Clears all log records and resets current cost metrics back to 0.
* **Endpoint:** `DELETE /api/v1/tokens/usage`
* **Headers:** `Authorization: Bearer <access_token>`
* **Response (200 OK):**
  ```json
  {
    "message": "Token usage records cleared successfully. Budget reset."
  }
  ```

---

## 7. Screenshot (`/screenshot`)

Endpoints for uploading, automatic scaling, and downloading/accessing a single printed screenshot.

### Upload Screenshot
Uploads a screenshot, automatically scaling its width to exactly 384 pixels (to optimize for a 58mm thermal printer page) while preserving the original aspect ratio. Only one screenshot is kept on the server; subsequent uploads overwrite the existing file.
* **Endpoint:** `POST /api/v1/screenshot/upload`
* **Headers:** `Authorization: Bearer <access_token>`
* **Request Body (Multipart Form-Data):**
  * `file`: (File) The image file to upload.
* **Response (201 Created):**
  ```json
  {
    "status": "success",
    "message": "Screenshot uploaded and scaled successfully.",
    "original_size": "800x600",
    "scaled_size": "384x288"
  }
  ```

### Download Screenshot
Access and download the currently saved screenshot. This endpoint is public for easy integration with printing devices.
* **Endpoint:** `GET /api/v1/screenshot/download`
* **Response (200 OK):** Serves the scaled image file as `image/png`.
* **Errors:**
  * `404 Not Found` if no screenshot has been uploaded yet.

