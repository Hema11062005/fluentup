
import os

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from google import genai

# --------------------------------------------------
# ENVIRONMENT CONFIGURATION
# --------------------------------------------------

load_dotenv()

api_key = os.getenv("GEMINI_API_KEY")

client = genai.Client(api_key=api_key) if api_key else None

# --------------------------------------------------
# FASTAPI APPLICATION
# --------------------------------------------------

app = FastAPI(
    title="FluentUp AI Backend",
    description="AI-powered English learning assistant",
    version="1.1.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


# --------------------------------------------------
# REQUEST AND RESPONSE MODELS
# --------------------------------------------------

class ChatRequest(BaseModel):
    message: str = Field(min_length=1, max_length=2000)
    scenario: str = "daily conversation"


class ChatResponse(BaseModel):
    reply: str


class SpeakingAnalysisRequest(BaseModel):
    transcript: str = Field(min_length=1, max_length=10000)
    topic: str = Field(min_length=1, max_length=200)
    duration_seconds: int = Field(ge=1, le=3600)
    words_per_minute: int = Field(ge=0, le=1000)


class SpeakingAnalysisResponse(BaseModel):
    analysis: str


# --------------------------------------------------
# HOME ENDPOINT
# --------------------------------------------------

@app.get("/")
def home():
    return {
        "message": "Welcome to FluentUp AI Backend!",
        "status": "running"
    }


# --------------------------------------------------
# HEALTH CHECK
# --------------------------------------------------

@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "gemini_configured": client is not None
    }


# --------------------------------------------------
# AI CHAT ENDPOINT
# --------------------------------------------------

@app.post("/chat", response_model=ChatResponse)
def chat(request: ChatRequest):

    if client is None:
        raise HTTPException(
            status_code=500,
            detail="Gemini API key is not configured."
        )

    prompt = f"""
You are FluentUp, a friendly English conversation assistant.

Conversation scenario: {request.scenario}

User message: {request.message}

Instructions:
1. Respond naturally and politely.
2. Correct grammar mistakes.
3. Explain corrections briefly.
4. Suggest natural English sentences.
5. Encourage the learner.
6. Use beginner-friendly English.
7. Continue with one relevant question.

Format:
AI Response:
Grammar Correction:
Explanation:
Natural English:
Your Turn:
"""

    try:
        response = client.models.generate_content(
            model="gemini-3.5-flash-lite",
            contents=prompt
        )

        if not response.text:
            raise HTTPException(
                status_code=502,
                detail="Gemini returned an empty response."
            )

        return ChatResponse(reply=response.text)

    except HTTPException:
        raise

    except Exception as error:
        print("Gemini Chat Error:", str(error))

        raise HTTPException(
            status_code=502,
            detail="Unable to generate an AI response."
        )


# --------------------------------------------------
# AI SPEAKING ANALYSIS ENDPOINT
# --------------------------------------------------

@app.post(
    "/analyze-speaking",
    response_model=SpeakingAnalysisResponse
)
def analyze_speaking(request: SpeakingAnalysisRequest):

    if client is None:
        raise HTTPException(
            status_code=500,
            detail="Gemini API key is not configured."
        )

    prompt = f"""
You are FluentUp AI Speaking Coach.

Your job is to evaluate an English learner's speaking
transcript and provide supportive, practical feedback.

Speaking topic:
{request.topic}

Speaking duration:
{request.duration_seconds} seconds

Words per minute:
{request.words_per_minute}

Learner's transcript:
{request.transcript}

Analyse the transcript carefully.

Provide the following sections:

1. OVERALL SCORE
Give a score out of 100.
Explain briefly why the learner received this score.
Assess only the transcript, not pronunciation or accent.

2. GRAMMAR ANALYSIS
Identify grammar mistakes.
For each mistake, provide:
- Original sentence or phrase.
- Corrected sentence.
- Brief explanation.

If there are no clear mistakes, say so.

3. VOCABULARY ANALYSIS
Evaluate word choice and vocabulary variety.
Suggest more natural or useful vocabulary.

4. SENTENCE STRUCTURE
Identify opportunities to improve sentence construction.
Provide better sentence examples.

5. FLUENCY ANALYSIS
Evaluate how naturally the ideas connect based on the transcript.
Use the supplied words-per-minute value as a pace indicator,
not as proof of speaking fluency.

6. STRENGTHS
Mention at least two genuine strengths when supported
by the transcript.

7. IMPROVEMENT SUGGESTIONS
Give three specific and practical suggestions.

8. PRACTICE SENTENCE
Provide one improved sentence related to the topic
for the learner to practise.

IMPORTANT:
- Be friendly and encouraging.
- Use simple English.
- Do not invent mistakes.
- Do not penalise a learner for a short transcript without
  explaining the limited evidence.
- Do not claim to measure pronunciation, accent, pauses,
  or vocal confidence from text alone.
- Make the feedback useful for a beginner.

Use clear headings and readable formatting.
"""

    try:
        response = client.models.generate_content(
            model="gemini-3.5-flash-lite",
            contents=prompt
        )

        if not response.text:
            raise HTTPException(
                status_code=502,
                detail="Gemini returned an empty analysis."
            )

        return SpeakingAnalysisResponse(
            analysis=response.text
        )

    except HTTPException:
        raise

    except Exception as error:
        print("Speaking Analysis Error:", str(error))

        raise HTTPException(
            status_code=502,
            detail="Unable to analyse the speaking transcript."
        )
