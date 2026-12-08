# Update design doc to use Gemini instead of Claude/OpenAI
with open('2026-12-07-fitness-nutrition-react-design.md', 'r') as f:
    content = f.read()

# Replace LLM API section
old_llm = "Free tier or paid (OpenAI API, Anthropic API)"
new_llm = "Free tier: 60 requests/minute (Gemini 1.5 Flash or Pro)"
content = content.replace(old_llm, new_llm)

old_streaming = "Streaming: Use API's streaming mode to send reasoning traces back to frontend"
new_streaming = "Streaming: Use Gemini's streaming API to send reasoning traces back to frontend"
content = content.replace(old_streaming, new_streaming)

old_fallback = 'Fallback: If unavailable, return "Agent unavailable, try again later"'
new_fallback = "Fallback: If quota exhausted, use cached recommendations or simple rule-based response"
content = content.replace(old_fallback, new_fallback)

old_header = "**LLM API (Claude/OpenAI)**"
new_header = "**LLM API (Google Gemini)**"
content = content.replace(old_header, new_header)

with open('2026-12-07-fitness-nutrition-react-design.md', 'w') as f:
    f.write(content)

print("OK - Updated to Gemini")
