
## PROJECT OVERVIEW
Create a Django web application that provides REST API endpoints and includes a secure password generator with external API integration.

## REQUIREMENTS

### Django Web Application
- Django 4.x framework with Django REST Framework
- API endpoint that calls external API (https://randomuser.me/api/)
- Clean project structure with proper separation of concerns
- Error handling and logging

### Password Generator Component
- Generate passwords of specified length (8-32 characters)
- Include uppercase, lowercase, numbers, and symbols
- Command-line interface with arguments
- Option to exclude similar characters (0, O, l, 1)
- Save generated passwords to a file (optional)

### Technical Requirements
- Use requests library for external API calls
- Implement service layer for API integration
- JSON response formatting
- Proper HTTP status codes
- Environment-based configuration

### External API Endpoint
- **GET /api/random-user/** - Calls https://randomuser.me/api/ and returns user data
- **GET /api/health/** - Health check endpoint

### Implementation Requirements
- Use Django REST Framework APIView
- Implement proper error handling with try-catch
- Return JSON responses with appropriate HTTP status codes
- Include timeout for external API calls (5 seconds)
- Service layer pattern for external API calls


### Security
- Use Python's `secrets` module for cryptographically secure randomness
- Validate input parameters
- Handle file I/O errors gracefully



## SUCCESS CRITERIA
- Django server starts without errors
- External API endpoint returns proper JSON data
- Password generator works from command line
- All tests pass
- Clean, documented code
- Proper error handling throughout
- README with clear setup instructions
EOF

