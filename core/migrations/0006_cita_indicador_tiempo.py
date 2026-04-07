from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('core', '0005_mascota_sexo'),
    ]

    operations = [
        migrations.AddField(
            model_name='cita',
            name='indicador_tiempo',
            field=models.CharField(
                db_column='indicador_tiempo',
                max_length=10,
                choices=[('AM', 'AM'), ('PM', 'PM')],
                default='AM',
            ),
        ),
    ]
