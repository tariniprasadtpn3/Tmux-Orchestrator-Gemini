#!/usr/bin/env python3
import requests
import json
import sys
import os
import time
import logging
from datetime import datetime, timedelta
import pickle
import re

os.makedirs('../log/gemini', exist_ok=True)

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('../log/gemini/gemini_orchestrator.log'),
        logging.StreamHandler()
    ]
)


class GeminiRateLimiter:
    def __init__(self, rpm_limit=15, rpd_limit=200):
        self.rpm_limit = rpm_limit
        self.rpd_limit = rpd_limit
        self.request_times = []
        self.daily_count = 0
        self.last_reset = datetime.now().date()
        self.state_file = "log/rate_limiter_state.pkl"
        self.load_state()

    def load_state(self):
        try:
            if os.path.exists(self.state_file):
                with open(self.state_file, 'rb') as f:
                    state = pickle.load(f)
                    if state['date'] == datetime.now().date():
                        self.daily_count = state['daily_count']
                        self.request_times = state['request_times']
        except Exception as e:
            logging.warning(f"Could not load rate limiter state: {e}")

    def save_state(self):
        try:
            state = {
                'date': datetime.now().date(),
                'daily_count': self.daily_count,
                'request_times': self.request_times
            }
            with open(self.state_file, 'wb') as f:
                pickle.dump(state, f)
        except Exception as e:
            logging.warning(f"Could not save rate limiter state: {e}")

    def can_make_request(self):
        now = datetime.now()

        # Reset daily count if new day
        if now.date() > self.last_reset:
            self.daily_count = 0
            self.last_reset = now.date()
            self.request_times = []

        # Check daily limit
        if self.daily_count >= self.rpd_limit:
            return False, f"Daily limit of {self.rpd_limit} requests exceeded"

        # Remove requests older than 1 minute
        cutoff_time = now - timedelta(minutes=1)
        self.request_times = [t for t in self.request_times if t > cutoff_time]

        # Check per-minute limit
        if len(self.request_times) >= self.rpm_limit:
            wait_time = 60 - (now - self.request_times[0]).seconds
            return False, f"Rate limit exceeded. Wait {wait_time} seconds"

        return True, "OK"

    def record_request(self):
        now = datetime.now()
        self.request_times.append(now)
        self.daily_count += 1
        self.save_state()


class FileManager:
    def __init__(self, base_project_dir="../projects"):
        self.base_project_dir = base_project_dir
        self.ensure_base_dir()

    def ensure_base_dir(self):
        """Ensure the base projects directory exists"""
        if not os.path.exists(self.base_project_dir):
            os.makedirs(self.base_project_dir)
            logging.info(f"Created base directory: {self.base_project_dir}")

    def create_project_folder(self, project_name):
        """Create a project folder with standardized naming"""
        # Sanitize project name
        safe_name = re.sub(r'[^a-zA-Z0-9_-]', '_', project_name.lower())
        safe_name = re.sub(r'_+', '_', safe_name)  # Remove multiple underscores
        safe_name = safe_name.strip('_')  # Remove leading/trailing underscores

        project_path = os.path.join(self.base_project_dir, safe_name)

        if not os.path.exists(project_path):
            os.makedirs(project_path)
            logging.info(f"Created project folder: {project_path}")

        return project_path

    def detect_file_type(self, content):
        """Detect file type based on content patterns"""
        content_lower = content.lower().strip()

        # Python detection
        if ('def ' in content or 'import ' in content or 'from ' in content or
                'if __name__' in content or content.startswith('#!/usr/bin/env python')):
            return 'py'

        # JavaScript detection
        if ('function ' in content or 'const ' in content or 'let ' in content or
                'var ' in content or 'console.log' in content or '=>' in content):
            return 'js'

        # HTML detection
        if ('<html' in content_lower or '<div' in content_lower or
                '<head' in content_lower or '<!doctype html' in content_lower):
            return 'html'

        # CSS detection
        if ('{' in content and '}' in content and ':' in content and
                ('margin' in content_lower or 'padding' in content_lower or
                 'color' in content_lower or 'font' in content_lower)):
            return 'css'

        # Shell script detection
        if (content.startswith('#!/bin/bash') or content.startswith('#!/bin/sh') or
                'echo ' in content or 'mkdir ' in content):
            return 'sh'

        # SQL detection
        if ('select ' in content_lower or 'create table' in content_lower or
                'insert into' in content_lower or 'update ' in content_lower):
            return 'sql'

        # JSON detection
        if content.strip().startswith('{') and content.strip().endswith('}'):
            try:
                json.loads(content)
                return 'json'
            except:
                pass

        return 'txt'

    def save_generated_content(self, content, project_name, filename_hint=None):
        """Save generated content overwriting existing .py file to avoid duplicates"""
        project_path = self.create_project_folder(project_name)

        # Detect file extension
        file_extension = self.detect_file_type(content)

        # Only save python files
        if file_extension != 'py':
            print(f"Skipping saving file with extension .{file_extension} (only saving .py files)")
            return None

        # Use project name as filename
        filename = f"{project_name.lower()}.py"
        filepath = os.path.join(project_path, filename)

        try:
            with open(filepath, 'w', encoding='utf-8') as f:
                f.write(content)

            logging.info(f"Saved file: {filepath}")
            print(f"✅ Saved Python file: {filepath}")
            return filepath
        except Exception as e:
            logging.error(f"Failed to save file {filepath}: {e}")
            print(f"Error saving file {filepath}: {e}")
            return None


class GeminiInterface:
    def __init__(self, api_key, model="gemini-2.0-flash"):
        self.api_key = api_key
        self.model = model
        self.rate_limiter = GeminiRateLimiter()
        self.file_manager = FileManager()
        self.base_url = "https://generativelanguage.googleapis.com/v1beta/models"

    def read_markdown_spec(self, spec_file):
        """Read project specification from markdown file"""
        try:
            with open(spec_file, 'r', encoding='utf-8') as f:
                content = f.read()
            logging.info(f"Read specification from: {spec_file}")
            return content
        except Exception as e:
            logging.error(f"Failed to read spec file {spec_file}: {e}")
            return None

    def extract_code_blocks(self, response):
        """Extract code blocks from Gemini response"""
        code_blocks = []

        # Pattern to match code blocks with language specification
        pattern = r'```(\w+)?\n(.*?)\n```'
        matches = re.findall(pattern, response, re.DOTALL)

        for language, code in matches:
            code_blocks.append({
                'language': language if language else 'unknown',
                'code': code.strip()
            })

        return code_blocks

    def create_files_from_response(self, response, project_name, agent_role='engineer'):
        """Dynamic multi-framework file creation with smart content detection"""
        code_blocks = self.extract_code_blocks(response)
        created_files = []

        # Role-based file extension permissions
        role_permissions = {
            'engineer': ['py', 'js', 'jsx', 'ts', 'tsx', 'vue', 'html', 'css', 'scss', 'json', 'md', 'txt', 'sh', 'sql',
                         'yaml', 'yml', 'xml', 'env'],
            'project_manager': [],  # PM creates no files
            'master': []  # Master creates no files
        }

        allowed_extensions = role_permissions.get(agent_role, [])

        # Restrict file creation for non-engineer roles
        if agent_role in ['master', 'project_manager']:
            print(f"⚠️  Role '{agent_role}' restricted from creating files. Only engineers create deliverables.")
            return []

        if not code_blocks:
            # Handle single block of code without markdown formatting
            filename_hint = self._detect_filename_from_content(response, project_name, 0)
            filepath = self.file_manager.save_generated_content(response, project_name, filename_hint)
            if filepath:
                created_files.append(filepath)
        else:
            # Process multiple code blocks
            for i, block in enumerate(code_blocks):
                language = block.get('language', 'plaintext')
                code = block.get('code', '')

                # Extract filename from comments or detect from content
                filename_hint = self._extract_filename_from_comments(code) or \
                                self._detect_filename_from_content(code, project_name, i, language)

                # Check file extension permissions
                file_ext = filename_hint.split('.')[-1] if '.' in filename_hint else 'txt'
                if file_ext not in allowed_extensions:
                    print(f"⚠️  Skipping {filename_hint} - extension '{file_ext}' not allowed for role '{agent_role}'")
                    continue

                filepath = self.file_manager.save_generated_content(code, project_name, filename_hint)
                if filepath:
                    created_files.append(filepath)

        if created_files:
            print(f"\n📁 Created {len(created_files)} files in project folder: projects/{project_name}/")
            for file in created_files:
                print(f"   ✅ {os.path.basename(file)}")
        else:
            print("⚠️  No files were created")

        return created_files

    def _extract_filename_from_comments(self, code):
        """Extract filename from code comments"""
        lines = code.splitlines()[:5]  # Check first 5 lines

        for line in lines:
            line_clean = line.strip().lower()
            # Look for various filename comment patterns
            patterns = [
                '# filename:', '# file:', '// filename:', '// file:',
                '<!-- filename:', '/* filename:', '# filepath:', '// filepath:'
            ]

            for pattern in patterns:
                if line_clean.startswith(pattern):
                    filename = line.split(':', 1)[1].strip()
                    # Remove common comment endings
                    filename = filename.replace('-->', '').replace('*/', '').strip()
                    return filename

        return None

    def _detect_filename_from_content(self, code, project_name, index, language='python'):
        """Smart filename detection based on code content and patterns"""
        code_lower = code.lower()

        # Framework-specific detection patterns
        if language in ['python', 'py']:
            return self._detect_python_filename(code, code_lower, index)
        elif language in ['javascript', 'js']:
            return self._detect_javascript_filename(code, code_lower, index)
        elif language in ['jsx']:
            return self._detect_react_filename(code, code_lower, index)
        elif language in ['typescript', 'ts']:
            return self._detect_typescript_filename(code, code_lower, index)
        elif language in ['tsx']:
            return self._detect_react_ts_filename(code, code_lower, index)
        elif language in ['vue']:
            return self._detect_vue_filename(code, code_lower, index)
        elif language in ['html']:
            return self._detect_html_filename(code, code_lower, index)
        elif language in ['css', 'scss']:
            return self._detect_css_filename(code, code_lower, index)
        elif language in ['json']:
            return self._detect_json_filename(code, code_lower, index)
        elif language in ['markdown', 'md']:
            return 'README.md'
        elif language in ['shell', 'sh', 'bash']:
            return f'script_{index + 1}.sh'
        elif language in ['sql']:
            return f'query_{index + 1}.sql'
        else:
            return f'file_{index + 1}.txt'

    def _detect_python_filename(self, code, code_lower, index):
        """Detect Python framework-specific filenames"""
        # Django detection
        if 'django' in code_lower:
            if 'manage.py' in code or 'django.core.management' in code:
                return 'manage.py'
            elif 'installed_apps' in code_lower or 'databases' in code_lower:
                return 'settings.py'
            elif 'urlpatterns' in code_lower and 'path(' in code:
                return 'urls.py'
            elif 'class.*view' in code_lower or 'apiview' in code_lower:
                return 'views.py'
            elif 'class.*model' in code_lower or 'models.model' in code_lower:
                return 'models.py'
            elif 'serializer' in code_lower:
                return 'serializers.py'
            elif 'admin.site.register' in code_lower:
                return 'admin.py'
            elif 'appconfig' in code_lower:
                return 'apps.py'

        # Flask detection
        elif 'flask' in code_lower:
            if 'flask(__name__)' in code_lower or 'app = flask' in code_lower:
                return 'app.py'
            elif '@app.route' in code_lower:
                return 'routes.py'
            elif 'sqlalchemy' in code_lower and 'class' in code_lower:
                return 'models.py'
            elif 'blueprint' in code_lower:
                return 'blueprints.py'

        # FastAPI detection
        elif 'fastapi' in code_lower:
            if 'fastapi()' in code_lower:
                return 'main.py'
            elif '@app.get' in code_lower or '@app.post' in code_lower:
                return 'routers.py'
            elif 'pydantic' in code_lower and 'basemodel' in code_lower:
                return 'schemas.py'

        # General Python patterns
        elif 'def test_' in code_lower or 'unittest' in code_lower:
            return 'tests.py'
        elif 'requirements' in code_lower or 'install_requires' in code_lower:
            return 'requirements.txt'
        elif 'def main(' in code_lower and 'if __name__' in code_lower:
            return 'main.py'
        elif 'class' in code_lower and 'def __init__' in code_lower:
            return 'models.py'
        else:
            return f'script_{index + 1}.py'

    def _detect_javascript_filename(self, code, code_lower, index):
        """Detect JavaScript framework-specific filenames"""
        # Node.js/Express detection
        if 'express' in code_lower:
            if 'express()' in code_lower or 'app = express' in code_lower:
                return 'app.js'
            elif 'app.listen' in code_lower:
                return 'server.js'
            elif 'router.' in code_lower or 'express.router' in code_lower:
                return 'routes.js'
            elif 'middleware' in code_lower:
                return 'middleware.js'

        # General Node.js patterns
        elif 'require(' in code_lower or 'module.exports' in code_lower:
            if 'package.json' in code_lower:
                return 'package.json'
            else:
                return 'index.js'

        # Browser JavaScript
        elif 'document.' in code_lower or 'window.' in code_lower:
            return 'script.js'

        else:
            return f'script_{index + 1}.js'

    def _detect_react_filename(self, code, code_lower, index):
        """Detect React component filenames"""
        if 'function app' in code_lower or 'const app' in code_lower:
            return 'App.jsx'
        elif 'reactdom.render' in code_lower or 'createroot' in code_lower:
            return 'index.jsx'
        elif 'function' in code_lower and 'return (' in code_lower:
            # Extract component name from function
            lines = code.splitlines()
            for line in lines:
                if 'function ' in line and '(' in line:
                    func_name = line.split('function ')[1].split('(')[0].strip()
                    return f'{func_name}.jsx'
            return f'Component_{index + 1}.jsx'
        else:
            return f'Component_{index + 1}.jsx'

    def _detect_typescript_filename(self, code, code_lower, index):
        """Detect TypeScript filenames"""
        if 'interface' in code_lower or 'type ' in code_lower:
            return 'types.ts'
        elif 'class' in code_lower and 'constructor' in code_lower:
            return 'models.ts'
        elif 'export default' in code_lower:
            return 'index.ts'
        else:
            return f'script_{index + 1}.ts'

    def _detect_react_ts_filename(self, code, code_lower, index):
        """Detect React TypeScript component filenames"""
        if 'function app' in code_lower:
            return 'App.tsx'
        elif 'reactdom' in code_lower:
            return 'index.tsx'
        else:
            return f'Component_{index + 1}.tsx'

    def _detect_vue_filename(self, code, code_lower, index):
        """Detect Vue.js component filenames"""
        if '<template>' in code_lower and '<script>' in code_lower:
            return f'Component_{index + 1}.vue'
        else:
            return f'Component_{index + 1}.vue'

    def _detect_html_filename(self, code, code_lower, index):
        """Detect HTML filenames"""
        if '<!doctype html>' in code_lower or '<html>' in code_lower:
            return 'index.html'
        else:
            return f'page_{index + 1}.html'

    def _detect_css_filename(self, code, code_lower, index):
        """Detect CSS filenames"""
        if '@import' in code_lower or 'variables' in code_lower:
            return 'styles.css'
        else:
            return f'styles_{index + 1}.css'

    def _detect_json_filename(self, code, code_lower, index):
        """Detect JSON configuration filenames"""
        if 'name' in code_lower and 'version' in code_lower and 'dependencies' in code_lower:
            return 'package.json'
        elif 'compilerOptions' in code_lower:
            return 'tsconfig.json'
        elif 'extends' in code_lower and 'rules' in code_lower:
            return '.eslintrc.json'
        else:
            return f'config_{index + 1}.json'

    def call_gemini(self, prompt, max_retries=3, temperature=0.7, max_tokens=2048):
        """Call Google Gemini API with rate limiting and retry logic"""

        # Check rate limits
        can_request, message = self.rate_limiter.can_make_request()
        if not can_request:
            logging.warning(f"Rate limit check failed: {message}")
            return f"Rate limit exceeded: {message}"

        headers = {'Content-Type': 'application/json'}

        data = {
            'contents': [
                {
                    'parts': [
                        {
                            'text': f"You are a helpful software engineer and coding assistant working in a tmux orchestrator environment. Current time: {datetime.now().isoformat()}\n\n{prompt}"}
                    ]
                }
            ],
            'generationConfig': {
                'temperature': temperature,
                'maxOutputTokens': max_tokens,
                'topP': 0.8,
                'topK': 10
            }
        }

        for attempt in range(max_retries):
            try:
                logging.info(f"Making Gemini API request (attempt {attempt + 1}/{max_retries})")

                response = requests.post(
                    f'{self.base_url}/{self.model}:generateContent?key={self.api_key}',
                    headers=headers,
                    json=data,
                    timeout=30
                )

                if response.status_code == 200:
                    self.rate_limiter.record_request()
                    result = response.json()

                    # FIXED: Robust response parsing
                    try:
                        candidates = result.get('candidates', [])
                        if not candidates:
                            raise ValueError('No candidates in response')

                        content_obj = candidates[0].get('content', {})
                        parts = content_obj.get('parts', [])
                        if not parts:
                            raise ValueError('No parts in response content')

                        content = parts[0].get('text', '')
                        if not content:
                            raise ValueError('No text content in response')

                        # Log token usage if available
                        if 'usageMetadata' in result:
                            usage = result['usageMetadata']
                            logging.info(f"Token usage: {usage}")

                        return content

                    except Exception as parse_error:
                        logging.error(f"Failed to parse Gemini response: {parse_error}")
                        logging.error(f"Response structure: {json.dumps(result, indent=2)}")
                        return f"Error parsing response: {parse_error}"

                elif response.status_code == 429:  # Rate limit exceeded
                    wait_time = 2 ** attempt * 60  # Exponential backoff
                    logging.warning(f"Rate limited by API. Waiting {wait_time} seconds...")
                    time.sleep(wait_time)
                    continue

                else:
                    logging.error(f"API error {response.status_code}: {response.text}")
                    if attempt == max_retries - 1:
                        return f"API Error {response.status_code}: {response.text}"
                    time.sleep(2 ** attempt)  # Exponential backoff

            except requests.exceptions.Timeout:
                logging.error(f"Request timeout (attempt {attempt + 1})")
                if attempt == max_retries - 1:
                    return "Error: Request timeout"
                time.sleep(2 ** attempt)

            except Exception as e:
                logging.error(f"Unexpected error: {e}")
                if attempt == max_retries - 1:
                    return f"Error: {e}"
                time.sleep(2 ** attempt)

        return "Error: Max retries exceeded"

def main():
    if len(sys.argv) < 2:
        print(
            "Usage: python3 llm_interface.py 'your prompt here' [temperature] [max_tokens] [project_name] [spec_file]")
        print("Examples:")
        print("  python3 llm_interface.py 'Create a password generator' 0.7 2048 password_gen")
        print("  python3 llm_interface.py 'Read spec and implement' 0.7 2048 web_app spec.md")
        sys.exit(1)

    prompt = sys.argv[1]
    temperature = float(sys.argv[2]) if len(sys.argv) > 2 else 0.7
    max_tokens = int(sys.argv[3]) if len(sys.argv) > 3 else 2048
    project_name = sys.argv[4] if len(sys.argv) > 4 else None
    spec_file = sys.argv[5] if len(sys.argv) > 5 else None

    api_key = os.environ.get("GEMINI_API_KEY")
    if not api_key:
        print("ERROR: Please set GEMINI_API_KEY environment variable")
        print("Get your free key from: https://aistudio.google.com")
        sys.exit(1)

    gemini = GeminiInterface(api_key)

    # If spec file is provided, read it and incorporate into prompt
    if spec_file:
        spec_content = gemini.read_markdown_spec(spec_file)
        if spec_content:
            enhanced_prompt = f"""Please read and implement the following project specification:

{spec_content}

Additional instructions: {prompt}

Please create all necessary files as specified in the project requirements. Generate complete, working code with proper error handling and documentation."""
        else:
            enhanced_prompt = prompt
    else:
        enhanced_prompt = prompt

    response = gemini.call_gemini(enhanced_prompt, temperature=temperature, max_tokens=max_tokens)

    # Create files if project name is provided
    if project_name:
        gemini.create_files_from_response(response, project_name)
        print("\n" + "=" * 60)

    print("GEMINI RESPONSE:")
    print("=" * 60)
    print(response)


if __name__ == "__main__":
    main()
