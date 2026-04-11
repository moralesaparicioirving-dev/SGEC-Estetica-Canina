from django.db import migrations, models

class Migration(migrations.Migration):

    dependencies = [
        ('core', '0006_cita_indicador_tiempo'),
    ]

    operations = [
        migrations.AlterField(
            model_name='telefonocliente',
            name='telefono',
            field=models.CharField(db_column='Telefono', max_length=15, unique=True),
        ),
    ]