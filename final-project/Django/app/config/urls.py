from django.contrib import admin
from django.db import connection
from django.http import HttpResponse
from django.urls import path


def index(request):
    with connection.cursor() as cursor:
        cursor.execute("SELECT version()")
        version = cursor.fetchone()[0]
    return HttpResponse(f"Django is running. Database: {version}", content_type="text/plain")


urlpatterns = [
    path("", index),
    path("admin/", admin.site.urls),
]
