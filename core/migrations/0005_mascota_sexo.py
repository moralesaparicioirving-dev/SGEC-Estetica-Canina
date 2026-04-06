from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('core', '0004_cita_creada_desde_app'),
    ]

    operations = [
        migrations.AddField(
            model_name='mascota',
            name='sexo',
            field=models.CharField(
                max_length=30,
                choices=[('Macho', 'Macho'), ('Hembra', 'Hembra')],
                default='Macho',
            ),
        ),
    ]
