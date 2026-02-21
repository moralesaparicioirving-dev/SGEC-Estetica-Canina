<?php
session_start();
if (!isset($_SESSION["empleado_id"])) {
    header("Location: index.html");
    exit;
}
$empNombre = htmlspecialchars($_SESSION["empleado_nom"]);
$empPuesto = htmlspecialchars($_SESSION["puesto"]);
?>
<!DOCTYPE html>
<html lang="es">
<head>
    <link rel="stylesheet" href="adminstyle.css" />
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>SB Admin - Dashboard</title>
</head>
<body>
    <div class="app-container">
        <!-- Botón Hamburguesa para Móvil -->
        <button class="mobile-menu-btn" id="mobileMenuBtn">☰</button>

        <!-- Overlay para cerrar el menú en móvil -->
        <div class="overlay" id="sidebarOverlay"></div>

        <!-- Sidebar -->
        <aside class="sidebar" id="sidebar">
            <div class="sidebar-header">
                <div class="logo">😊</div>
                <span class="sidebar-title">SB ADMIN 2</span>
            </div>

            <nav class="menu-section">
                <div class="menu-item active" data-page="dashboard">
                    <span class="menu-icon">🏠</span>
                    <span class="menu-text">Dashboard</span>
                </div>
            </nav>

            <div class="menu-section">
                <div class="section-title">INTERFACE</div>
                
                <div class="menu-item" data-page="components">
                    <span class="menu-icon">⚙️</span>
                    <span class="menu-text">Servicios</span>
                    <span class="menu-arrow">›</span>
                </div>

                <div class="menu-item" data-page="utilities">
                    <span class="menu-icon">🔧</span>
                    <span class="menu-text">Pagos</span>
                    <span class="menu-arrow">›</span>
                </div>
            </div>

            <div class="menu-section">
                <div class="section-title">ADDONS</div>
                
                <div class="menu-item" data-page="pages">
                    <span class="menu-icon">📄</span>
                    <span class="menu-text">Clientes</span>
                    <span class="menu-arrow">›</span>
                </div>

                <div class="menu-item" data-page="charts">
                    <span class="menu-icon">📊</span>
                    <span class="menu-text">Mascotas</span>
                </div>

                <div class="menu-item" data-page="tables">
                    <span class="menu-icon">📋</span>
                    <span class="menu-text">Citas</span>
                </div>
            </div>

            <button class="toggle-btn" id="toggleSidebar">‹</button>
        </aside>

        <!-- Contenido Principal -->
        <main class="main-content">
            <!-- Topbar -->
            <header class="topbar">
                <div class="search-box">
                    <input type="text" placeholder="Search for...">
                    <button>🔍</button>
                </div>

                <div class="topbar-right">
                    <div class="notification-icon">
                        🔔
                        <span class="badge">3+</span>
                    </div>
                    <div class="notification-icon">
                        ✉️
                        <span class="badge">7</span>
                    </div>
                    <div class="user-profile">
                        <span class="user-name">Valerie Luna</span>
                        <div class="user-avatar">VL</div>
                    </div>
                </div>
            </header>

            <!-- Área de Contenido Dinámico -->
            <div class="content-area">
                <!-- Página Dashboard -->
                <div class="page-content active" id="dashboard">
                    <h1 class="page-title">Dashboard</h1>
                    
                    <div class="cards-grid">
                        <div class="stat-card">
                            <div class="stat-title">Earnings (Monthly)</div>
                            <div class="stat-value">$40,000</div>
                        </div>
                        <div class="stat-card success">
                            <div class="stat-title">Earnings (Annual)</div>
                            <div class="stat-value">$215,000</div>
                        </div>
                        <div class="stat-card warning">
                            <div class="stat-title">Tasks</div>
                            <div class="stat-value">50%</div>
                        </div>
                        <div class="stat-card danger">
                            <div class="stat-title">Pending Requests</div>
                            <div class="stat-value">18</div>
                        </div>
                    </div>

                    <div class="data-table">
                        <h3 style="margin-bottom: 20px; color: #5a5c69;">Recent Activity</h3>
                        <table>
                            <thead>
                                <tr>
                                    <th>Date</th>
                                    <th>User</th>
                                    <th>Action</th>
                                    <th>Status</th>
                                </tr>
                            </thead>
                            <tbody>
                                <tr>
                                    <td>2025-02-15</td>
                                    <td>John Doe</td>
                                    <td>Login</td>
                                    <td>✓ Success</td>
                                </tr>
                                <tr>
                                    <td>2025-02-15</td>
                                    <td>Jane Smith</td>
                                    <td>Update Profile</td>
                                    <td>✓ Success</td>
                                </tr>
                                <tr>
                                    <td>2025-02-14</td>
                                    <td>Mike Johnson</td>
                                    <td>Upload File</td>
                                    <td>⚠ Pending</td>
                                </tr>
                            </tbody>
                        </table>
                    </div>
                </div>

                <!-- Página Components -->
                <div class="page-content" id="components">
                    <h1 class="page-title">Components</h1>
                    <div class="data-table">
                        <h3 style="margin-bottom: 20px;">UI Components</h3>
                        <p style="color: #858796; line-height: 1.6;">
                            Aquí puedes agregar todos tus componentes de interfaz como botones, 
                            tarjetas, modales, formularios, etc. Esta sección se carga dinámicamente 
                            sin recargar toda la página.
                        </p>
                    </div>
                </div>

                <!-- Página Utilities -->
                <div class="page-content" id="utilities">
                    <h1 class="page-title">Utilities</h1>
                    <div class="data-table">
                        <h3 style="margin-bottom: 20px;">Utility Classes</h3>
                        <p style="color: #858796; line-height: 1.6;">
                            Sección de utilidades y herramientas del sistema.
                        </p>
                    </div>
                </div>

                <!-- Página Clientes -->
                <div class="page-content" id="pages">
                    <h1 class="page-title">Clientes</h1>

                    <!-- Toolbar: búsqueda + botón alta -->
                    <div class="data-table">
                        <div class="table-toolbar">
                            <div class="table-search">
                                🔍
                                <input type="text" id="searchCliente" placeholder="Buscar por nombre o correo..." oninput="filtrarClientes()">
                            </div>
                            <button class="btn-action btn-primary-action" onclick="abrirModal('modalAlta')">
                                ➕ Nuevo Cliente
                            </button>
                        </div>

                        <div style="overflow-x:auto;">
                            <table id="tablaClientes">
                                <thead>
                                    <tr>
                                        <th>ID</th>
                                        <th>Nombre</th>
                                        <th>Teléfono</th>
                                        <th>Correo</th>
                                        <th>Mascotas</th>
                                        <th>Estado</th>
                                        <th>Acciones</th>
                                    </tr>
                                </thead>
                                <tbody id="tbodyClientes">
                                    <tr data-nombre="carlos garcía" data-correo="carlos@example.com">
                                        <td>#001</td>
                                        <td><strong>Carlos García</strong></td>
                                        <td>664-123-4567</td>
                                        <td><a href="/cdn-cgi/l/email-protection" class="__cf_email__" data-cfemail="dab9bba8b6b5a99abfa2bbb7aab6bff4b9b5b7">[email&#160;protected]</a></td>
                                        <td>2 mascotas</td>
                                        <td><span class="cliente-status activo">Activo</span></td>
                                        <td>
                                            <div class="row-actions">
                                                <button class="btn-row btn-row-info"  onclick="abrirConsulta('Carlos García','664-123-4567','carlos@example.com','2026-01-10','Activo','Max (Golden Retriever), Lola (Poodle)')">👁 Ver</button>
                                                <button class="btn-row btn-row-warn"  onclick="abrirEdicion('001','Carlos','García','664-123-4567','carlos@example.com')">✏️ Editar</button>
                                                <button class="btn-row btn-row-danger" onclick="abrirBaja('Carlos García','001')">🚫 Baja</button>
                                            </div>
                                        </td>
                                    </tr>
                                    <tr data-nombre="maría lópez" data-correo="maria@example.com">
                                        <td>#002</td>
                                        <td><strong>María López</strong></td>
                                        <td>664-987-6543</td>
                                        <td><a href="/cdn-cgi/l/email-protection" class="__cf_email__" data-cfemail="eb868a99828aab8e938a869b878ec5888486">[email&#160;protected]</a></td>
                                        <td>1 mascota</td>
                                        <td><span class="cliente-status activo">Activo</span></td>
                                        <td>
                                            <div class="row-actions">
                                                <button class="btn-row btn-row-info"  onclick="abrirConsulta('María López','664-987-6543','maria@example.com','2026-01-15','Activo','Rocky (Bulldog Francés)')">👁 Ver</button>
                                                <button class="btn-row btn-row-warn"  onclick="abrirEdicion('002','María','López','664-987-6543','maria@example.com')">✏️ Editar</button>
                                                <button class="btn-row btn-row-danger" onclick="abrirBaja('María López','002')">🚫 Baja</button>
                                            </div>
                                        </td>
                                    </tr>
                                    <tr data-nombre="juan pérez" data-correo="juan@example.com">
                                        <td>#003</td>
                                        <td><strong>Juan Pérez</strong></td>
                                        <td>664-555-1234</td>
                                        <td><a href="/cdn-cgi/l/email-protection" class="__cf_email__" data-cfemail="2e445b4f406e4b564f435e424b004d4143">[email&#160;protected]</a></td>
                                        <td>3 mascotas</td>
                                        <td><span class="cliente-status inactivo">Inactivo</span></td>
                                        <td>
                                            <div class="row-actions">
                                                <button class="btn-row btn-row-info"  onclick="abrirConsulta('Juan Pérez','664-555-1234','juan@example.com','2025-11-20','Inactivo','Bella (Chihuahua), Luna (Maltés), Rex (Labrador)')">👁 Ver</button>
                                                <button class="btn-row btn-row-warn"  onclick="abrirEdicion('003','Juan','Pérez','664-555-1234','juan@example.com')">✏️ Editar</button>
                                                <button class="btn-row btn-row-danger" onclick="abrirBaja('Juan Pérez','003')">🚫 Baja</button>
                                            </div>
                                        </td>
                                    </tr>
                                    <tr data-nombre="ana martínez" data-correo="ana@example.com">
                                        <td>#004</td>
                                        <td><strong>Ana Martínez</strong></td>
                                        <td>664-321-9876</td>
                                        <td><a href="/cdn-cgi/l/email-protection" class="__cf_email__" data-cfemail="c2a3aca382a7baa3afb2aea7eca1adaf">[email&#160;protected]</a></td>
                                        <td>1 mascota</td>
                                        <td><span class="cliente-status activo">Activo</span></td>
                                        <td>
                                            <div class="row-actions">
                                                <button class="btn-row btn-row-info"  onclick="abrirConsulta('Ana Martínez','664-321-9876','ana@example.com','2026-02-01','Activo','Coco (Pomerania)')">👁 Ver</button>
                                                <button class="btn-row btn-row-warn"  onclick="abrirEdicion('004','Ana','Martínez','664-321-9876','ana@example.com')">✏️ Editar</button>
                                                <button class="btn-row btn-row-danger" onclick="abrirBaja('Ana Martínez','004')">🚫 Baja</button>
                                            </div>
                                        </td>
                                    </tr>
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>

                <!-- Página Charts -->
                <div class="page-content" id="charts">
                    <h1 class="page-title">Charts</h1>
                    <div class="data-table">
                        <h3 style="margin-bottom: 20px;">Data Visualization</h3>
                        <p style="color: #858796; line-height: 1.6;">
                            Aquí puedes integrar Chart.js, ApexCharts o cualquier otra librería de gráficas.
                        </p>
                    </div>
                </div>

                <!-- Página Tables -->
                <div class="page-content" id="tables">
                    <h1 class="page-title">Tables</h1>
                    <div class="data-table">
                        <h3 style="margin-bottom: 20px;">Data Tables</h3>
                        <table>
                            <thead>
                                <tr>
                                    <th>ID</th>
                                    <th>Name</th>
                                    <th>Email</th>
                                    <th>Status</th>
                                </tr>
                            </thead>
                            <tbody>
                                <tr>
                                    <td>001</td>
                                    <td>Carlos García</td>
                                    <td><a href="/cdn-cgi/l/email-protection" class="__cf_email__" data-cfemail="fc9f9d8e90938fbc99849d918c9099d29f9391">[email&#160;protected]</a></td>
                                    <td>Active</td>
                                </tr>
                                <tr>
                                    <td>002</td>
                                    <td>María López</td>
                                    <td><a href="/cdn-cgi/l/email-protection" class="__cf_email__" data-cfemail="5b363a29323a1b3e233a362b373e75383436">[email&#160;protected]</a></td>
                                    <td>Active</td>
                                </tr>
                                <tr>
                                    <td>003</td>
                                    <td>Juan Pérez</td>
                                    <td><a href="/cdn-cgi/l/email-protection" class="__cf_email__" data-cfemail="a7cdd2c6c9e7c2dfc6cad7cbc289c4c8ca">[email&#160;protected]</a></td>
                                    <td>Inactive</td>
                                </tr>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </main>
    </div><!-- /app-container -->

    <!-- ══════════════════════════════════════════
         MODAL 1 — ALTA (Nuevo Cliente)
    ══════════════════════════════════════════ -->
    <div class="modal-overlay" id="modalAlta">
        <div class="modal-box">
            <div class="modal-header">
                <div>
                    <h3>➕ Registrar nuevo cliente</h3>
                    <p>Completa todos los campos obligatorios (*)</p>
                </div>
                <button class="modal-close-btn" onclick="cerrarModal('modalAlta')">✕</button>
            </div>
            <div class="modal-body">
                <div class="m-form-grid">
                    <div class="m-form-group">
                        <label class="m-label">Nombre *</label>
                        <input class="m-input" id="alta-nombre" type="text" placeholder="Ej: Carlos">
                        <span class="m-error-msg" id="err-alta-nombre">Campo obligatorio</span>
                    </div>
                    <div class="m-form-group">
                        <label class="m-label">Primer Apellido *</label>
                        <input class="m-input" id="alta-apellido" placeholder="Apellido paterno" />
                        <span class="m-error-msg" id="err-alta-apellido">Campo requerido</span>
                    </div>

                    <div class="m-form-group">
                        <label class="m-label">Segundo Apellido</label>
                        <input class="m-input" id="alta-segapel" placeholder="Apellido materno (opcional)" />
                    </div>
                    <div class="m-form-group">
                        <label class="m-label">Teléfono *</label>
                        <input class="m-input" id="alta-tel" type="text" placeholder="664-000-0000" maxlength="15">
                        <span class="m-error-msg" id="err-alta-tel">Ingresa un teléfono válido</span>
                    </div>
                    <div class="m-form-group">
                        <label class="m-label">Estado</label>
                        <select class="m-select" id="alta-estado">
                            <option value="Activo">Activo</option>
                            <option value="Inactivo">Inactivo</option>
                        </select>
                    </div>
                    <div class="m-form-group full">
                        <label class="m-label">Correo electrónico *</label>
                        <input class="m-input" id="alta-email" type="email" placeholder="correo@ejemplo.com">
                        <span class="m-error-msg" id="err-alta-email">Ingresa un correo válido</span>
                    </div>
                </div>
            </div>
            <div class="modal-footer">
                <button class="btn-action" style="background:#f8f9fc;color:#5a5c69;border:1px solid #e3e6f0;" onclick="cerrarModal('modalAlta')">Cancelar</button>
                <button class="btn-action btn-primary-action" onclick="guardarAlta()">💾 Guardar cliente</button>
            </div>
        </div>
    </div>

    <!-- ══════════════════════════════════════════
         MODAL 2 — CONSULTA (Ver detalle)
    ══════════════════════════════════════════ -->
    <div class="modal-overlay" id="modalConsulta">
        <div class="modal-box modal-lg">
            <div class="modal-header">
                <div>
                    <h3>👁 Detalle del cliente</h3>
                    <p>Información completa del registro</p>
                </div>
                <button class="modal-close-btn" onclick="cerrarModal('modalConsulta')">✕</button>
            </div>
            <div class="modal-body">
                <div class="detail-grid" id="consultaContenido"></div>
            </div>
            <div class="modal-footer">
                <button class="btn-action" style="background:#f8f9fc;color:#5a5c69;border:1px solid #e3e6f0;" onclick="cerrarModal('modalConsulta')">Cerrar</button>
            </div>
        </div>
    </div>

    <!-- ══════════════════════════════════════════
         MODAL 3 — EDICIÓN (Modificar datos)
    ══════════════════════════════════════════ -->
    <div class="modal-overlay" id="modalEdicion">
        <div class="modal-box">
            <div class="modal-header">
                <div>
                    <h3>✏️ Editar cliente</h3>
                    <p id="edicion-subtitulo">Modifica los datos del cliente</p>
                </div>
                <button class="modal-close-btn" onclick="cerrarModal('modalEdicion')">✕</button>
            </div>
            <div class="modal-body">
                <div class="m-form-grid">
                    <div class="m-form-group">
                        <label class="m-label">ID (no editable)</label>
                        <input class="m-input" id="edit-id" disabled>
                    </div>
                    <div class="m-form-group">
                        <label class="m-label">Estado</label>
                        <select class="m-select" id="edit-estado">
                            <option value="Activo">Activo</option>
                            <option value="Inactivo">Inactivo</option>
                        </select>
                    </div>
                    <div class="m-form-group">
                        <label class="m-label">Nombre *</label>
                        <input class="m-input" id="edit-nombre" type="text">
                        <span class="m-error-msg" id="err-edit-nombre">Campo obligatorio</span>
                    </div>
                    <div class="m-form-group">
                        <label class="m-label">Apellido *</label>
                        <input class="m-input" id="edit-apellido" type="text">
                        <span class="m-error-msg" id="err-edit-apellido">Campo obligatorio</span>
                    </div>
                    <div class="m-form-group">
                        <label class="m-label">Segundo Apellido</label>
                        <input class="m-input" id="edit-segapel" placeholder="Apellido materno (opcional)" />
                    </div>
                    <div class="m-form-group">
                        <label class="m-label">Teléfono *</label>
                        <input class="m-input" id="edit-tel" type="text">
                        <span class="m-error-msg" id="err-edit-tel">Ingresa un teléfono válido</span>
                    </div>
                    <div class="m-form-group">
                        <label class="m-label">Correo electrónico *</label>
                        <input class="m-input" id="edit-email" type="email">
                        <span class="m-error-msg" id="err-edit-email">Correo inválido</span>
                    </div>
                </div>
            </div>
            <div class="modal-footer">
                <button class="btn-action" style="background:#f8f9fc;color:#5a5c69;border:1px solid #e3e6f0;" onclick="cerrarModal('modalEdicion')">Cancelar</button>
                <button class="btn-action" style="background:#f6c23e;color:#1a1f2e;font-weight:700;" onclick="guardarEdicion()">💾 Guardar cambios</button>
            </div>
        </div>
    </div>

    <!-- ══════════════════════════════════════════
         MODAL 4 — BAJA (Confirmar desactivación)
    ══════════════════════════════════════════ -->
    <div class="modal-overlay" id="modalBaja">
        <div class="modal-box modal-sm">
            <div class="modal-header">
                <div>
                    <h3>🚫 Dar de baja cliente</h3>
                    <p>Esta acción cambiará el estado a Inactivo</p>
                </div>
                <button class="modal-close-btn" onclick="cerrarModal('modalBaja')">✕</button>
            </div>
            <div class="modal-body">
                <div class="confirm-icon">⚠️</div>
                <div class="confirm-text">
                    <h4 id="baja-nombre-display">¿Dar de baja a este cliente?</h4>
                    <p>El cliente pasará a estado <strong>Inactivo</strong> y no podrá tener nuevas citas asignadas.<br>Esta acción puede revertirse editando el cliente.</p>
                </div>
            </div>
            <div class="modal-footer">
                <button class="btn-action" style="background:#f8f9fc;color:#5a5c69;border:1px solid #e3e6f0;" onclick="cerrarModal('modalBaja')">Cancelar</button>
                <button class="btn-action" style="background:#e74a3b;color:white;font-weight:700;" onclick="confirmarBaja()">🚫 Sí, dar de baja</button>
            </div>
        </div>
    </div>
















    <!-- Toast de notificación -->
    <div class="toast" id="toast">
        <span id="toastIcon">✅</span>
        <span id="toastMsg">Operación exitosa</span>
    </div>

    <script data-cfasync="false" src="/cdn-cgi/scripts/5c5dd728/cloudflare-static/email-decode.min.js"></script><script>
        const sidebar = document.getElementById('sidebar');
        const toggleBtn = document.getElementById('toggleSidebar');
        const mobileMenuBtn = document.getElementById('mobileMenuBtn');
        const sidebarOverlay = document.getElementById('sidebarOverlay');

        // Función para detectar si estamos en móvil
        function isMobile() {
            return window.innerWidth <= 768;
        }

        // Toggle Sidebar (solo en desktop)
        toggleBtn.addEventListener('click', () => {
            if (!isMobile()) {
                sidebar.classList.toggle('collapsed');
                toggleBtn.textContent = sidebar.classList.contains('collapsed') ? '›' : '‹';
            }
        });

        // Abrir/Cerrar menú en móvil
        mobileMenuBtn.addEventListener('click', () => {
            if (isMobile()) {
                sidebar.classList.toggle('mobile-hidden');
                sidebar.classList.toggle('mobile-open');
                sidebarOverlay.classList.toggle('active');
                mobileMenuBtn.classList.toggle('hidden'); // Ocultar botón cuando menú está abierto
            }
        });

        // Cerrar menú al hacer click en el sidebarOverlay
        sidebarOverlay.addEventListener('click', () => {
            sidebar.classList.add('mobile-hidden');
            sidebar.classList.remove('mobile-open');
            sidebarOverlay.classList.remove('active');
            mobileMenuBtn.classList.remove('hidden'); // Mostrar botón nuevamente
        });

        // Al redimensionar ventana, re-inicializar
        window.addEventListener('resize', () => {
            if (!isMobile()) {
                sidebar.classList.remove('mobile-hidden');
                sidebar.classList.remove('mobile-open');
                sidebarOverlay.classList.remove('active');
                mobileMenuBtn.classList.remove('hidden');
                mobileMenuBtn.style.display = 'none';
            } else {
                mobileMenuBtn.style.display = 'flex';
                if (!sidebar.classList.contains('mobile-open')) {
                    sidebar.classList.add('mobile-hidden');
                }
            }
        });

        // Inicialización correcta según el tamaño real de pantalla al cargar
        function initSidebar() {
            if (isMobile()) {
                sidebar.classList.add('mobile-hidden');
                sidebar.classList.remove('mobile-open');
                mobileMenuBtn.style.display = 'flex';
            } else {
                sidebar.classList.remove('mobile-hidden');
                sidebar.classList.remove('mobile-open');
                mobileMenuBtn.style.display = 'none';
            }
        }

        // Ejecutar al cargar la página
        initSidebar();

        // ============================================
        // NAVEGACIÓN SPA - ESTO ES LO IMPORTANTE
        // ============================================
        const menuItems = document.querySelectorAll('.menu-item[data-page]');
        const pages = document.querySelectorAll('.page-content');

        menuItems.forEach(item => {
            item.addEventListener('click', function() {
                // Obtener el ID de la página a mostrar
                const pageId = this.getAttribute('data-page');
                
                // Remover clase active de todos los items del menú
                menuItems.forEach(mi => mi.classList.remove('active'));
                
                // Agregar clase active al item clickeado
                this.classList.add('active');
                
                // Ocultar todas las páginas
                pages.forEach(page => page.classList.remove('active'));
                
                // Mostrar la página seleccionada
                const targetPage = document.getElementById(pageId);
                if (targetPage) {
                    targetPage.classList.add('active');
                }

                // En móvil, cerrar el menú después de seleccionar
                if (isMobile()) {
                    sidebar.classList.add('mobile-hidden');
                    sidebar.classList.remove('mobile-open');
                    sidebarOverlay.classList.remove('active');
                    mobileMenuBtn.classList.remove('hidden'); // Mostrar botón nuevamente
                }
            });
        });
        // ============================================
        // MÓDULO CLIENTES — MODALES
        // ============================================

        let clienteBajaId   = null;
        let clienteBajaFila = null;

        // — Abrir / Cerrar modal genérico —
        function abrirModal(id) {
            document.getElementById(id).classList.add('open');
        }

        function cerrarModal(id) {
            document.getElementById(id).classList.remove('open');
        }

        // Cerrar al hacer click fuera
        document.querySelectorAll('.modal-overlay').forEach(ov => {
            ov.addEventListener('click', function(e) {
                if (e.target === this) cerrarModal(this.id);
            });
        });

        // — Toast de notificación —
        function mostrarToast(msg, icono = '✅') {
            const t = document.getElementById('toast');
            document.getElementById('toastMsg').textContent  = msg;
            document.getElementById('toastIcon').textContent = icono;
            t.classList.add('show');
            setTimeout(() => t.classList.remove('show'), 3000);
        }

        // — Validación de campos —
        function mValidar(inputId, errId) {
            const el  = document.getElementById(inputId);
            const err = document.getElementById(errId);
            const mal = !el.value.trim();
            el.classList.toggle('m-error', mal);
            err.classList.toggle('show', mal);
            return !mal;
        }

        function mValidarEmail(inputId, errId) {
            const el  = document.getElementById(inputId);
            const err = document.getElementById(errId);
            const mal = !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(el.value.trim());
            el.classList.toggle('m-error', mal);
            err.classList.toggle('show', mal);
            return !mal;
        }

        function limpiarErrores(ids) {
            ids.forEach(id => {
                const el = document.getElementById(id);
                if (el) { el.classList.remove('m-error'); }
            });
            document.querySelectorAll('.m-error-msg').forEach(e => e.classList.remove('show'));
        }

        // ── MODAL 1: ALTA ──────────────────────────
        function guardarAlta() {
            limpiarErrores(['alta-nombre','alta-apellido','alta-tel','alta-email']);
            const ok = [
                mValidar('alta-nombre',   'err-alta-nombre'),
                mValidar('alta-apellido', 'err-alta-apellido'),
                mValidar('alta-tel',      'err-alta-tel'),
                mValidarEmail('alta-email','err-alta-email')
            ].every(v => v);
            if (!ok) return;

            const nombre   = document.getElementById('alta-nombre').value.trim();
            const apellido = document.getElementById('alta-apellido').value.trim();
            const tel      = document.getElementById('alta-tel').value.trim();
            const email    = document.getElementById('alta-email').value.trim();
            const estado   = document.getElementById('alta-estado').value;

            // Generar ID nuevo
            const rows    = document.querySelectorAll('#tbodyClientes tr');
            const nuevoId = String(rows.length + 1).padStart(3, '0');

            // Agregar fila a la tabla
            const tbody = document.getElementById('tbodyClientes');
            const tr = document.createElement('tr');
            tr.setAttribute('data-nombre', (nombre + ' ' + apellido).toLowerCase());
            tr.setAttribute('data-correo', email.toLowerCase());
            const estadoClass = estado === 'Activo' ? 'activo' : 'inactivo';
            tr.innerHTML = `
                <td>#${nuevoId}</td>
                <td><strong>${nombre} ${apellido}</strong></td>
                <td>${tel}</td>
                <td>${email}</td>
                <td>0 mascotas</td>
                <td><span class="cliente-status ${estadoClass}">${estado}</span></td>
                <td>
                    <div class="row-actions">
                        <button class="btn-row btn-row-info"   onclick="abrirConsulta('${nombre} ${apellido}','${tel}','${email}','${new Date().toLocaleDateString('es-MX')}','${estado}','Sin mascotas')">👁 Ver</button>
                        <button class="btn-row btn-row-warn"   onclick="abrirEdicion('${nuevoId}','${nombre}','${apellido}','${tel}','${email}')">✏️ Editar</button>
                        <button class="btn-row btn-row-danger" onclick="abrirBaja('${nombre} ${apellido}','${nuevoId}')">🚫 Baja</button>
                    </div>
                </td>`;
            tbody.appendChild(tr);

            // Limpiar y cerrar
            ['alta-nombre','alta-apellido','alta-tel','alta-email'].forEach(id => document.getElementById(id).value = '');
            document.getElementById('alta-estado').value = 'Activo';
            cerrarModal('modalAlta');
            mostrarToast(`Cliente "${nombre} ${apellido}" registrado correctamente`);
        }

        // ── MODAL 2: CONSULTA ──────────────────────
        function abrirConsulta(nombre, tel, email, fecha, estado, mascotas) {
            const estadoColor = estado === 'Activo' ? '#155724' : '#721c24';
            const estadoBg    = estado === 'Activo' ? '#d4edda' : '#f8d7da';
            document.getElementById('consultaContenido').innerHTML = `
                <div class="detail-item full">
                    <div class="detail-key">👤 Nombre completo</div>
                    <div class="detail-val" style="font-size:17px">${nombre}</div>
                </div>
                <div class="detail-item">
                    <div class="detail-key">📞 Teléfono</div>
                    <div class="detail-val">${tel}</div>
                </div>
                <div class="detail-item">
                    <div class="detail-key">📧 Correo electrónico</div>
                    <div class="detail-val">${email}</div>
                </div>
                <div class="detail-item">
                    <div class="detail-key">📅 Fecha de registro</div>
                    <div class="detail-val">${fecha}</div>
                </div>
                <div class="detail-item">
                    <div class="detail-key">🔘 Estado</div>
                    <div class="detail-val">
                        <span style="background:${estadoBg};color:${estadoColor};padding:4px 12px;border-radius:20px;font-size:12px;font-weight:700">${estado}</span>
                    </div>
                </div>
                <div class="detail-item full">
                    <div class="detail-key">🐾 Mascotas registradas</div>
                    <div class="detail-val">${mascotas}</div>
                </div>`;
            abrirModal('modalConsulta');
        }

        // ── MODAL 3: EDICIÓN ───────────────────────
        function abrirEdicion(id, nombre, apellido, tel, email) {
            document.getElementById('edit-id').value      = '#' + id;
            document.getElementById('edit-nombre').value  = nombre;
            document.getElementById('edit-apellido').value = apellido;
            document.getElementById('edit-tel').value     = tel;
            document.getElementById('edit-email').value   = email;
            document.getElementById('edicion-subtitulo').textContent = `Editando: ${nombre} ${apellido}`;
            limpiarErrores(['edit-nombre','edit-apellido','edit-tel','edit-email']);
            abrirModal('modalEdicion');
        }

        function guardarEdicion() {
            limpiarErrores(['edit-nombre','edit-apellido','edit-tel','edit-email']);
            const ok = [
                mValidar('edit-nombre',   'err-edit-nombre'),
                mValidar('edit-apellido', 'err-edit-apellido'),
                mValidar('edit-tel',      'err-edit-tel'),
                mValidarEmail('edit-email','err-edit-email')
            ].every(v => v);
            if (!ok) return;

            const nombre   = document.getElementById('edit-nombre').value.trim();
            const apellido = document.getElementById('edit-apellido').value.trim();
            cerrarModal('modalEdicion');
            mostrarToast(`Datos de "${nombre} ${apellido}" actualizados`, '✏️');
        }

        // ── MODAL 4: BAJA ──────────────────────────
        function abrirBaja(nombre, id) {
            clienteBajaId = id;
            document.getElementById('baja-nombre-display').textContent = `¿Dar de baja a "${nombre}"?`;
            // Guardar referencia al botón de baja para actualizar la fila
            clienteBajaFila = { nombre, id };
            abrirModal('modalBaja');
        }

        function confirmarBaja() {
            // Buscar la fila por el ID y cambiar el badge a Inactivo
            const filas = document.querySelectorAll('#tbodyClientes tr');
            filas.forEach(tr => {
                const idCell = tr.querySelector('td:first-child');
                if (idCell && idCell.textContent.includes(clienteBajaId)) {
                    const badge = tr.querySelector('.cliente-status');
                    if (badge) {
                        badge.textContent = 'Inactivo';
                        badge.className   = 'cliente-status inactivo';
                    }
                }
            });
            cerrarModal('modalBaja');
            mostrarToast(`Cliente dado de baja correctamente`, '🚫');
        }

        // ── BÚSQUEDA e
        // ── BÚSQUEDA en tabla ────────────────────────────────
        function filtrarClientes() {
            const q = document.getElementById('searchCliente').value.toLowerCase();
            document.querySelectorAll('#tbodyClientes tr').forEach(tr => {
                const nom = (tr.getAttribute('data-nombre') || '').toLowerCase();
                const cor = (tr.getAttribute('data-correo') || '').toLowerCase();
                tr.style.display = (nom.includes(q) || cor.includes(q)) ? '' : 'none';
            });
        }

        </script>

    <!-- =====================================================
         LÓGICA DE CLIENTES — fetch a api/clientes.php
         Reemplaza las funciones estáticas del HTML original
    ====================================================== -->
    <script>
    // ── Constante de la API ──────────────────────────────────
    const API_CLIENTES = 'api/clientes.php';

    // ── Mostrar nombre de sesión en topbar ───────────────────
    (function () {
        const emp = JSON.parse(sessionStorage.getItem('empleado') || '{}');
        if (emp.nombre) {
            const el = document.querySelector('.user-name');
            if (el) el.textContent = emp.nombre;
            const av = document.querySelector('.user-avatar');
            if (av) {
                const partes = emp.nombre.split(' ');
                av.textContent = (partes[0][0] + (partes[1]?.[0] || '')).toUpperCase();
            }
        }
    })();

    // ── Botón cerrar sesión ──────────────────────────────────
    document.querySelector('.user-profile').addEventListener('click', function() {
        if (confirm('¿Deseas cerrar sesión?')) {
            fetch('api/logout.php').finally(() => {
                sessionStorage.clear();
                window.location.href = 'index.html';
            });
        }
    });

    // ══════════════════════════════════════════════════════════
    //  CARGAR CLIENTES desde la BD al iniciar
    // ══════════════════════════════════════════════════════════
    async function cargarClientes() {
        try {
            const res  = await fetch(API_CLIENTES);
            const data = await res.json();
            if (!data.ok) { console.error(data.mensaje); return; }

            const tbody = document.getElementById('tbodyClientes');
            tbody.innerHTML = '';   // limpiar filas estáticas

            data.data.forEach(c => agregarFilaCliente(c));
        } catch (err) {
            console.error('Error al cargar clientes:', err);
        }
    }

    function agregarFilaCliente(c) {
        const tbody     = document.getElementById('tbodyClientes');
        const numId     = String(c.clave).padStart(3, '0');
        const nombreFull = `${c.nombre} ${c.primerApel}${c.segApel ? ' ' + c.segApel : ''}`.trim();
        const mascotas  = c.total_mascotas > 0
            ? `${c.total_mascotas} mascota${c.total_mascotas !== '1' ? 's' : ''}`
            : '0 mascotas';
        const estadoClass = c.estado === 'Activo' ? 'activo' : 'inactivo';

        const tr = document.createElement('tr');
        tr.setAttribute('data-id',     c.clave);
        tr.setAttribute('data-nombre', nombreFull.toLowerCase());
        tr.setAttribute('data-correo', (c.correo || '').toLowerCase());

        tr.innerHTML = `
            <td>#${numId}</td>
            <td><strong>${nombreFull}</strong></td>
            <td>${c.telefono || '—'}</td>
            <td>${c.correo  || '—'}</td>
            <td>${mascotas}</td>
            <td><span class="cliente-status ${estadoClass}">${c.estado}</span></td>
            <td>
                <div class="row-actions">
                    <button class="btn-row btn-row-info"
                        onclick="abrirConsulta('${nombreFull}','${c.telefono||'—'}','${c.correo||'—'}','${c.estado}','${mascotas}')">
                        👁 Ver
                    </button>
                    <button class="btn-row btn-row-warn"
                        onclick="abrirEdicion('${c.clave}','${c.nombre}','${c.primerApel}','${c.segApel||''}','${c.telefono||''}','${c.correo||''}')">
                        ✏️ Editar
                    </button>
                    <button class="btn-row btn-row-danger"
                        onclick="abrirBaja('${nombreFull}','${c.clave}')">
                        🚫 Baja
                    </button>
                </div>
            </td>`;
        tbody.appendChild(tr);
    }

    // ══════════════════════════════════════════════════════════
    //  REEMPLAZAR guardarAlta — ahora hace POST a la API
    // ══════════════════════════════════════════════════════════
    async function guardarAlta() {
        limpiarErrores(['alta-nombre','alta-apellido','alta-tel','alta-email']);
        const ok = [
            mValidar('alta-nombre',   'err-alta-nombre'),
            mValidar('alta-apellido', 'err-alta-apellido'),
            mValidar('alta-tel',      'err-alta-tel'),
            mValidarEmail('alta-email','err-alta-email')
        ].every(v => v);
        if (!ok) return;

        const payload = {
            nombre:    document.getElementById('alta-nombre').value.trim(),
            primerApel:document.getElementById('alta-apellido').value.trim(),
            segApel:   document.getElementById('alta-segapel')?.value.trim() || '',
            correo:    document.getElementById('alta-email').value.trim(),
            telefono:  document.getElementById('alta-tel').value.trim(),
            estado:    document.getElementById('alta-estado').value
        };

        try {
            const res  = await fetch(API_CLIENTES, {
                method:  'POST',
                headers: { 'Content-Type': 'application/json' },
                body:    JSON.stringify(payload)
            });
            const data = await res.json();

            if (data.ok) {
                // Recargar tabla completa desde BD
                await cargarClientes();
                ['alta-nombre','alta-apellido','alta-tel','alta-email'].forEach(id => {
                    const el = document.getElementById(id);
                    if (el) el.value = '';
                });
                document.getElementById('alta-estado').value = 'Activo';
                cerrarModal('modalAlta');
                mostrarToast(`Cliente "${payload.nombre} ${payload.primerApel}" registrado correctamente`);
            } else {
                mostrarToast('⚠️ ' + data.mensaje, '❌');
            }
        } catch (err) {
            mostrarToast('⚠️ Error de conexión', '❌');
        }
    }

    // ══════════════════════════════════════════════════════════
    //  REEMPLAZAR abrirEdicion — ahora incluye segApel y tel
    // ══════════════════════════════════════════════════════════
    function abrirEdicion(id, nombre, apellido, segApel, tel, email) {
        document.getElementById('edit-id').value       = id;
        document.getElementById('edit-nombre').value   = nombre;
        document.getElementById('edit-apellido').value = apellido;
        document.getElementById('edit-tel').value      = tel;
        document.getElementById('edit-email').value    = email;

        const segEl = document.getElementById('edit-segapel');
        if (segEl) segEl.value = segApel || '';

        document.getElementById('edicion-subtitulo').textContent = `Editando: ${nombre} ${apellido}`;
        limpiarErrores(['edit-nombre','edit-apellido','edit-tel','edit-email']);
        abrirModal('modalEdicion');
    }

    // ══════════════════════════════════════════════════════════
    //  REEMPLAZAR guardarEdicion — ahora hace PUT a la API
    // ══════════════════════════════════════════════════════════
    async function guardarEdicion() {
        limpiarErrores(['edit-nombre','edit-apellido','edit-tel','edit-email']);
        const ok = [
            mValidar('edit-nombre',   'err-edit-nombre'),
            mValidar('edit-apellido', 'err-edit-apellido'),
            mValidar('edit-tel',      'err-edit-tel'),
            mValidarEmail('edit-email','err-edit-email')
        ].every(v => v);
        if (!ok) return;

        const id = document.getElementById('edit-id').value;
        const payload = {
            nombre:    document.getElementById('edit-nombre').value.trim(),
            primerApel:document.getElementById('edit-apellido').value.trim(),
            segApel:   document.getElementById('edit-segapel')?.value.trim() || '',
            correo:    document.getElementById('edit-email').value.trim(),
            telefono:  document.getElementById('edit-tel').value.trim()
        };

        try {
            const res  = await fetch(`${API_CLIENTES}?id=${id}`, {
                method:  'PUT',
                headers: { 'Content-Type': 'application/json' },
                body:    JSON.stringify(payload)
            });
            const data = await res.json();

            if (data.ok) {
                await cargarClientes();
                cerrarModal('modalEdicion');
                mostrarToast(`Datos de "${payload.nombre} ${payload.primerApel}" actualizados`, '✏️');
            } else {
                mostrarToast('⚠️ ' + data.mensaje, '❌');
            }
        } catch (err) {
            mostrarToast('⚠️ Error de conexión', '❌');
        }
    }

    // ══════════════════════════════════════════════════════════
    //  REEMPLAZAR confirmarBaja — ahora hace DELETE a la API
    // ══════════════════════════════════════════════════════════
    async function confirmarBaja() {
        try {
            const res  = await fetch(`${API_CLIENTES}?id=${clienteBajaId}`, {
                method: 'DELETE'
            });
            const data = await res.json();

            if (data.ok) {
                await cargarClientes();
                cerrarModal('modalBaja');
                mostrarToast('Cliente dado de baja correctamente', '🚫');
            } else {
                mostrarToast('⚠️ ' + data.mensaje, '❌');
            }
        } catch (err) {
            mostrarToast('⚠️ Error de conexión', '❌');
        }
    }

    // ── Cargar clientes al abrir la página ───────────────────
    document.addEventListener('DOMContentLoaded', cargarClientes);

    </script>
</body>
</html>
