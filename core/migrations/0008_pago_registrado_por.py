from django.db import migrations, models
import django.db.models.deletion


class Migration(migrations.Migration):

    dependencies = [
        ('core', '0007_telefonocliente_unique'),
    ]

    operations = [
        migrations.AddField(
            model_name='pago',
            name='registrado_por',
            field=models.ForeignKey(blank=True, db_column='registrado_por', null=True, on_delete=django.db.models.deletion.DO_NOTHING, to='core.empleado'),
        ),
    ]