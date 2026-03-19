from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('core', '0003_cita_empleado'),
    ]

    operations = [
        migrations.AddField(
            model_name='cita',
            name='creada_desde_app',
            field=models.BooleanField(default=False),
        ),
    ]
