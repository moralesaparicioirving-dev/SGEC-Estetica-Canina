-- ============================================================
--  MIGRACIÓN: agregar columna `estado` a la tabla `cliente`
--  Ejecuta este script UNA sola vez en phpMyAdmin o MySQL
-- ============================================================

ALTER TABLE `cliente`
  ADD COLUMN `estado` VARCHAR(10) NOT NULL DEFAULT 'Activo'
  AFTER `correo`;
