from django.urls import path
from . import views

urlpatterns = [
    path('', views.login_view, name='login'),
    path('logout/', views.logout_view, name='logout'),
    path('administrativo/', views.administrativo, name='administrativo'),
    path('api/clientes', views.api_clientes, name='api_clientes'),
    path('api/clientes/<int:pk>', views.api_cliente_detalle, name='api_cliente_detalle'),
    path('api/mascotas', views.api_mascotas, name='api_mascotas'),
    path('api/mascotas/<int:pk>', views.api_mascota_detalle, name='api_mascota_detalle'),
    path('api/citas', views.api_citas, name='api_citas'),
    path('api/citas/<int:pk>', views.api_cita_detalle, name='api_cita_detalle'),
    path('api/pagos', views.api_pagos, name='api_pagos'),
    path('api/servicios', views.api_servicios, name='api_servicios'),
    path('api/catalogos', views.api_catalogos, name='api_catalogos'),
    path('api/login/', views.api_login, name='api_login'),
]
