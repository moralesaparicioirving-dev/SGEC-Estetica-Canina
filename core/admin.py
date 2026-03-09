from django.contrib import admin
from .models import *

admin.site.register(Cliente)
admin.site.register(Empleado)
admin.site.register(Servicio)
admin.site.register(Cita)
admin.site.register(DetalleCita)

