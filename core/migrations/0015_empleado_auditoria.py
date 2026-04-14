# Migration: add ultima_modificacion and modificado_por to Empleado

from django.db import migrations, models
import django.db.models.deletion


class Migration(migrations.Migration):

    dependencies = [
        ('core', '0014_auditoria_cliente_mascota_cita_pago'),
    ]

    operations = [
        migrations.AddField(
            model_name='empleado',
            name='ultima_modificacion',
            field=models.DateTimeField(blank=True, null=True),
        ),
        migrations.AddField(
            model_name='empleado',
            name='modificado_por',
            field=models.ForeignKey(
                blank=True,
                db_column='modificado_por_empleado',
                null=True,
                on_delete=django.db.models.deletion.SET_NULL,
                related_name='modificaciones_empleados',
                to='core.empleado',
            ),
        ),
    ]
