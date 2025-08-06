# llm_interface.py
import os
import subprocess
import json

def create_django_project(project_name, project_dir):
    """
    Creates a Django project with DRF setup.

    Args:
        project_name (str): The name of the Django project.
        project_dir (str): The directory where the project will be created.

    Returns:
        bool: True if the project was created successfully, False otherwise.
    """
    try:
        # Create the project directory if it doesn't exist
        os.makedirs(project_dir, exist_ok=True)

        # Create the Django project
        subprocess.run(["django-admin", "startproject", project_name, project_dir], check=True)

        # Navigate into the project directory
        project_path = os.path.join(project_dir, project_name)
        os.chdir(project_path)

        # Create a Django app
        subprocess.run(["python", "manage.py", "startapp", "api"], check=True)

        # Install DRF
        subprocess.run(["pip", "install", "djangorestframework"], check=True)

        # Add DRF to installed apps
        settings_file = os.path.join(project_path, project_name, "settings.py")
        with open(settings_file, "r") as f:
            settings_content = f.read()

        installed_apps_line = "INSTALLED_APPS = ["
        if installed_apps_line in settings_content:
            new_installed_apps = settings_content.replace(installed_apps_line, installed_apps_line + "\n    'rest_framework',")
        else:
            print("INSTALLED_APPS not found in settings.py")
            return False

        with open(settings_file, "w") as f:
            f.write(new_installed_apps)

        # Create basic API views
        views_file = os.path.join(project_path, "api", "views.py")
        with open(views_file, "w") as f:
            f.write("""
from rest_framework.views import APIView
from rest_framework.response import Response

class ExampleView(APIView):
    def get(self, request):
        return Response({"message": "Hello, world!"})
""")

        # Create basic API urls
        urls_file = os.path.join(project_path, "api", "urls.py")
        with open(urls_file, "w") as f:
            f.write("""
from django.urls import path
from api.views import ExampleView

urlpatterns = [
    path('example/', ExampleView.as_view()),
]
""")

        # Include API urls in main urls
        main_urls_file = os.path.join(project_path, project_name, "urls.py")
        with open(main_urls_file, "r") as f:
            main_urls_content = f.read()

        include_line = "from django.urls import include, path"
        if include_line in main_urls_content:
            new_main_urls = main_urls_content.replace(include_line, include_line + "\\nfrom django.urls import include")
        else:
            print("include line not found in main urls.py")
            return False

        urlpatterns_line = "urlpatterns = ["
        if urlpatterns_line in new_main_urls:
            new_main_urls = new_main_urls.replace(urlpatterns_line, urlpatterns_line + "\n    path('api/', include('api.urls')),")
        else:
            print("urlpatterns line not found in main urls.py")
            return False


        with open(main_urls_file, "w") as f:
            f.write(new_main_urls)


        # Apply migrations
        subprocess.run(["python", "manage.py", "migrate"], check=True)


        return True

    except subprocess.CalledProcessError as e:
        print(f"Error executing command: {e}")
        return False
    except Exception as e:
        print(f"An error occurred: {e}")
        return False


project_name = "DjangoPasswordAPI"
project_dir = "projects"
if create_django_project(project_name, project_dir):
    print(f"Django project '{project_name}' created successfully in '{project_dir}'.")
else:
    print(f"Failed to create Django project '{project_name}' in '{project_dir}'.")