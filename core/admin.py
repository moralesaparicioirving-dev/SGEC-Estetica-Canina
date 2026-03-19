from django.contrib import admin
from .models import (
    Area, Puesto, Empleado, TelefonoEmpleado,
    EstadoCliente, Cliente, TelefonoCliente,
    Tamano, Raza, EstadoMascota, Mascota,
    EstadoCita, Cita, Servicio, DetalleCita,
    TipoPago, Pago
)

admin.site.register(Area)
admin.site.register(Puesto)
admin.site.register(Empleado)
admin.site.register(TelefonoEmpleado)
admin.site.register(EstadoCliente)
admin.site.register(Cliente)
admin.site.register(TelefonoCliente)
admin.site.register(Tamano)
admin.site.register(Raza)
admin.site.register(EstadoMascota)
admin.site.register(Mascota)
admin.site.register(EstadoCita)
admin.site.register(Cita)
admin.site.register(Servicio)
admin.site.register(DetalleCita)
admin.site.register(TipoPago)
admin.site.register(Pago)
