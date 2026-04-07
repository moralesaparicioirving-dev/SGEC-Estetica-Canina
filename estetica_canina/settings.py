import os
from pathlib import Path
import pymysql


# Soporte para MySQL/MariaDB
pymysql.version_info = (2, 2, 1, "final", 0)
pymysql.install_as_MySQLdb()

BASE_DIR = Path(__file__).resolve().parent.parent

# ── SEGURIDAD ─────────────────────────────────────────────────────────────────
SECRET_KEY = 'django-insecure-cambia-esta-clave-en-produccion-!@#$%^&*()'
DEBUG = False #a ver q sale con esta chingadera 

# Permite conexión desde navegador, emulador Android y dispositivos reales en la misma red
# ALLOWED_HOSTS = ['192.168.1.5', '127.0.0.1', 'localhost'] ORIGINAL
ALLOWED_HOSTS = ['*'] # Poner el asterisco * le dice a Django "acepta conexiones desde cualquier IP"

# Evita el error 500 en POST sin diagonal final (las APIs usan /api/mascotas sin slash)
APPEND_SLASH = False

# ── APPS INSTALADAS ───────────────────────────────────────────────────────────
INSTALLED_APPS = [
    'django.contrib.admin',
    'django.contrib.auth',
    'django.contrib.contenttypes',
    'django.contrib.sessions',
    'django.contrib.messages',
    'django.contrib.staticfiles',

    # Librerías para la app móvil (Flutter)
    'rest_framework',
    'corsheaders',

    # App principal
    'core',
]

# ── MIDDLEWARE ─────────────────────────────────────────────────────────────────
MIDDLEWARE = [
    'corsheaders.middleware.CorsMiddleware',   # DEBE ir primero para CORS/Flutter
    'django.middleware.security.SecurityMiddleware',
    'django.contrib.sessions.middleware.SessionMiddleware',
    'django.middleware.common.CommonMiddleware',
    'django.middleware.csrf.CsrfViewMiddleware',
    'django.contrib.auth.middleware.AuthenticationMiddleware',
    'django.contrib.messages.middleware.MessageMiddleware',
    'django.middleware.clickjacking.XFrameOptionsMiddleware',
]

# ── CORS: Permite que Flutter se conecte desde cualquier origen ───────────────
CORS_ALLOW_ALL_ORIGINS = True

ROOT_URLCONF = 'estetica_canina.urls'

# ── TEMPLATES ─────────────────────────────────────────────────────────────────
TEMPLATES = [
    {
        'BACKEND': 'django.template.backends.django.DjangoTemplates',
        'DIRS': [os.path.join(BASE_DIR, 'templates')],
        'APP_DIRS': True,
        'OPTIONS': {
            'context_processors': [
                'django.template.context_processors.debug',
                'django.template.context_processors.request',
                'django.contrib.auth.context_processors.auth',
                'django.contrib.messages.context_processors.messages',
            ],
        },
    },
]

WSGI_APPLICATION = 'estetica_canina.wsgi.application'

# ── BASE DE DATOS MySQL ───────────────────────────────────────────────────────
# IMPORTANTE: El nombre de la BD es "estetica_canina" (con guion bajo, sin espacio)
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.mysql',
        'NAME': 'estetica canina',
        'USER': 'root',
        'PASSWORD': '',          # Cambia si tu MySQL tiene contraseña
        'HOST': 'localhost',
        'PORT': '3306',
        'OPTIONS': {
            'charset': 'utf8mb4',
        }
    }
}

# ── REGIONAL (Tijuana / México) ───────────────────────────────────────────────
LANGUAGE_CODE = 'es-mx'
TIME_ZONE = 'America/Tijuana'
USE_I18N = True
USE_TZ = False   # False para que las fechas/horas no usen UTC en la BD

# ── ARCHIVOS ESTÁTICOS ────────────────────────────────────────────────────────
STATIC_URL = '/static/'
STATICFILES_DIRS = [os.path.join(BASE_DIR, 'static')]
STATIC_ROOT = BASE_DIR / 'staticfiles'

DEFAULT_AUTO_FIELD = 'django.db.models.BigAutoField'

# ── DRF (Django REST Framework) ───────────────────────────────────────────────
REST_FRAMEWORK = {
    'DEFAULT_AUTHENTICATION_CLASSES': [
        'rest_framework.authentication.SessionAuthentication',
    ],
    'DEFAULT_PERMISSION_CLASSES': [
        'rest_framework.permissions.AllowAny',
    ],
}

# ── EMAIL (Gmail SMTP) ────────────────────────────────────────────────────────
EMAIL_BACKEND = 'django.core.mail.backends.smtp.EmailBackend'
EMAIL_HOST = 'smtp.gmail.com'
EMAIL_PORT = 587
EMAIL_USE_TLS = True
EMAIL_USE_SSL = False
EMAIL_HOST_USER = 'caninaestetica787@gmail.com'
EMAIL_HOST_PASSWORD = 'uftc sadz qgos szzr'
DEFAULT_FROM_EMAIL = 'Estetica Canina <caninaestetica787@gmail.com>'

# Para producción (seguridad)
SECURE_SSL_REDIRECT = False   # Railway maneja HTTPS