import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import api, { mensajeError } from '../services/api';
import socket from '../services/socket';
import { useAuth } from '../context/AuthContext';
import './AdminMallplaza.css';

const pesos = (valor) => new Intl.NumberFormat('es-CO', {
  style: 'currency',
  currency: 'COP',
  maximumFractionDigits: 0,
}).format(valor || 0);

const fechaHora = (valor) => valor
  ? new Intl.DateTimeFormat('es-CO', { dateStyle: 'short', timeStyle: 'short' }).format(new Date(valor))
  : '—';

const duracion = (inicio, fin = Date.now()) => {
  const segundos = Math.max(0, Math.floor((new Date(fin).getTime() - new Date(inicio).getTime()) / 1000));
  const horas = Math.floor(segundos / 3600);
  const minutos = Math.floor((segundos % 3600) / 60);
  return horas ? `${horas} h ${minutos} min` : `${minutos} min`;
};

const valorEstimado = (inicio, fin = Date.now()) => {
  const horas = Math.max(1, Math.ceil((new Date(fin).getTime() - new Date(inicio).getTime()) / 3600000));
  return horas * 2000;
};

const ESTADO_TEXTO = {
  libre: 'Disponible',
  reservado: 'Apartado',
  ocupado: 'Ocupado',
  mantenimiento: 'Mantenimiento',
  pendiente: 'Pendiente',
  pagado: 'Pagado',
  rechazado: 'Rechazado',
  en_proceso_salida: 'En proceso de salida',
};

export default function AdminMallplaza() {
  const { usuario, logout } = useAuth();
  const [datos, setDatos] = useState(null);
  const [error, setError] = useState('');
  const [accion, setAccion] = useState('');
  const [ahora, setAhora] = useState(0);
  const [parqueaderoId, setParqueaderoId] = useState('');
  const [numeroPuesto, setNumeroPuesto] = useState('');
  const [buscarPuesto, setBuscarPuesto] = useState('');
  const [estadoPuesto, setEstadoPuesto] = useState('todos');

  const cargar = useCallback(async () => {
    try {
      const { data } = await api.get('/admin/dashboard');
      setDatos(data);
      setAhora(Date.now());
      setError('');
      setParqueaderoId((actual) => actual || data.parqueaderos[0]?._id || '');
    } catch (err) {
      setError(mensajeError(err, 'No se pudo cargar el panel administrativo'));
    }
  }, []);

  useEffect(() => {
    cargar();
    const intervalo = window.setInterval(cargar, 15000);
    const reloj = window.setInterval(() => setAhora(Date.now()), 1000);
    const actualizar = () => cargar();
    socket.on('puesto_actualizado', actualizar);
    socket.on('registro_actualizado', actualizar);
    return () => {
      window.clearInterval(intervalo);
      window.clearInterval(reloj);
      socket.off('puesto_actualizado', actualizar);
      socket.off('registro_actualizado', actualizar);
    };
  }, [cargar]);

  const puestos = useMemo(() => datos?.puestos || [], [datos]);
  const puestosFiltrados = useMemo(() => puestos.filter((puesto) => (
    (estadoPuesto === 'todos' || puesto.estado === estadoPuesto)
    && `${puesto.numero} ${puesto.parqueaderoId}`.toLowerCase().includes(buscarPuesto.toLowerCase())
  )), [puestos, estadoPuesto, buscarPuesto]);
  const registrosActivos = useMemo(() => datos?.registros || [], [datos]);

  async function ejecutar(clave, operacion) {
    setAccion(clave);
    try {
      await operacion();
      await cargar();
    } catch (err) {
      setError(mensajeError(err, 'No se pudo completar la operación'));
    } finally {
      setAccion('');
    }
  }

  function revisarPago(pago, estado) {
    const pregunta = estado === 'pagado'
      ? '¿Confirmaste el pago fuera de la aplicación? Al aprobarlo se registrará automáticamente la salida y se liberará el puesto.'
      : '¿Confirmas que el pago fue rechazado?';
    if (!window.confirm(pregunta)) return;
    ejecutar(pago._id, async () => {
      if (estado === 'pagado' && !pago.registro?._id) {
        throw new Error('No se puede liberar el puesto porque el pago no tiene un registro asociado.');
      }
      await api.put(`/admin/pagos/${pago._id}/estado`, { estado });
      if (estado === 'pagado') {
        await api.put(`/admin/registros/${pago.registro._id}/salida`);
      }
    });
  }

  function registrarSalida(registro) {
    if (!window.confirm(`¿Confirmas que el vehículo ${registro.placa} ya salió físicamente?`)) return;
    ejecutar(registro._id, () => api.put(`/admin/registros/${registro._id}/salida`));
  }

  function alternarMantenimiento(puesto) {
    const mantenimiento = puesto.estado !== 'mantenimiento';
    ejecutar(puesto._id, () => api.put(
      `/admin/puestos/${puesto._id}/mantenimiento`,
      { mantenimiento },
    ));
  }

  function retirarPuesto(puesto) {
    if (!window.confirm(`¿Retirar el puesto ${puesto.numero}? Se conservará su historial.`)) return;
    ejecutar(puesto._id, () => api.delete(`/puestos/${puesto._id}`));
  }

  function agregarPuesto(evento) {
    evento.preventDefault();
    if (!parqueaderoId || !numeroPuesto.trim()) return;
    ejecutar('nuevo-puesto', async () => {
      await api.post('/puestos', { parqueaderoId, numero: numeroPuesto.trim(), tipo: 'carro' });
      setNumeroPuesto('');
    });
  }

  if (!datos && !error) {
    return <main className="mall-admin mall-admin-cargando"><p>Cargando panel Mallplaza...</p></main>;
  }

  return (
    <main className="mall-admin">
      <header className="mall-admin-header">
        <div>
          <p className="mall-admin-eyebrow">MALLPLAZA · CONTROL OPERATIVO</p>
          <h1>Panel de administración</h1>
          <p>Sesión de {usuario?.nombre || 'administrador'} · tarifa base $2.000 COP por hora iniciada</p>
        </div>
        <div className="mall-admin-header-actions">
          <button type="button" className="mall-button mall-button-secondary" onClick={cargar}>Actualizar</button>
          <button type="button" className="mall-button mall-button-secondary" onClick={logout}>Cerrar sesión</button>
        </div>
      </header>

      {error && <div className="mall-alert" role="alert">{error}</div>}
      {datos && (
        <>
          <section className="mall-kpis" aria-label="Estadísticas del parqueadero">
            <Kpi label="Total de puestos" value={datos.estadisticas.total} />
            <Kpi label="Disponibles" value={datos.estadisticas.disponibles} tono="verde" />
            <Kpi label="Ocupados" value={datos.estadisticas.ocupados} tono="azul" />
            <Kpi label="Apartados" value={datos.estadisticas.apartados} tono="ambar" />
            <Kpi label="Pendientes de pago" value={datos.estadisticas.pendientesPago} tono="ambar" />
            <Kpi label="Ingresos de hoy" value={pesos(datos.estadisticas.ingresosHoy)} tono="morado" />
          </section>

          <section className="mall-panel-card">
            <div className="mall-section-heading">
              <div><h2>Historial de pagos</h2><p>Registro de solicitudes, método, referencia y validación autorizada.</p></div>
            </div>
            {!datos.pagosRecientes.length ? <p className="mall-empty">Aún no hay pagos registrados.</p> : (
              <div className="mall-table-wrap">
                <table className="mall-table">
                  <thead><tr><th>Fecha</th><th>Cliente</th><th>Puesto / placa</th><th>Método</th><th>Referencia</th><th>Valor</th><th>Estado</th><th>Validado por</th></tr></thead>
                  <tbody>
                    {datos.pagosRecientes.map((pago) => (
                      <tr key={pago._id}>
                        <td>{fechaHora(pago.fechaConfirmacion || pago.createdAt)}</td>
                        <td>{pago.usuario?.nombre || pago.usuario?.email || 'Cliente'}</td>
                        <td>{pago.registro?.puesto?.numero || '—'} · {pago.registro?.placa || '—'}</td>
                        <td>{pago.metodo}</td>
                        <td>{pago.referencia || '—'}</td>
                        <td>{pesos(pago.valor)}</td>
                        <td><span className={`mall-status mall-${pago.estado}`}>{ESTADO_TEXTO[pago.estado] || pago.estado}</span></td>
                        <td>{pago.confirmadoPor?.nombre || '—'}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </section>

          <section className="mall-panel-card">
            <div className="mall-section-heading">
              <div><h2>Pagos por revisar</h2><p>Aprobar solo después de comprobar el pago fuera de la aplicación.</p></div>
              <span className="mall-count">{datos.pagosPendientes.length}</span>
            </div>
            {!datos.pagosPendientes.length ? <p className="mall-empty">No hay pagos pendientes de validación.</p> : (
              <div className="mall-table-wrap">
                <table className="mall-table">
                  <thead><tr><th>Cliente</th><th>Puesto / placa</th><th>Método</th><th>Referencia</th><th>Valor</th><th>Solicitud</th><th>Acción</th></tr></thead>
                  <tbody>
                    {datos.pagosPendientes.map((pago) => (
                      <tr key={pago._id}>
                        <td>{pago.usuario?.nombre || pago.usuario?.email || 'Cliente'}</td>
                        <td>{pago.registro?.puesto?.numero || '—'} · {pago.registro?.placa || '—'}</td>
                        <td>{pago.metodo}</td>
                        <td>{pago.referencia || '—'}</td>
                        <td><strong>{pesos(pago.valor)}</strong></td>
                        <td>{fechaHora(pago.createdAt)}</td>
                        <td className="mall-actions">
                        <button disabled={!!accion} onClick={() => revisarPago(pago, 'pagado')}>Confirmar y liberar puesto</button>
                          <button className="mall-danger" disabled={!!accion} onClick={() => revisarPago(pago, 'rechazado')}>Rechazar</button>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </section>

          <section className="mall-panel-card">
            <div className="mall-section-heading">
              <div><h2>Control de tiempo, pagos y salida</h2><p>El contador y la tarifa se estiman con las fechas del servidor; al confirmar el pago se registra la salida y se libera el puesto.</p></div>
            </div>
            {!registrosActivos.length ? <p className="mall-empty">No hay vehículos dentro del parqueadero.</p> : (
              <div className="mall-table-wrap">
                <table className="mall-table">
                  <thead><tr><th>Puesto</th><th>Cliente</th><th>Vehículo</th><th>Contador</th><th>Tarifa / total</th><th>Pago</th><th>Estado vehículo</th><th>Acción</th></tr></thead>
                  <tbody>
                    {registrosActivos.map((r) => {
                      const finalizado = !!r.horaSalida;
                      const final = r.horaSalida || ahora;
                      const total = r.valorCobrado ?? valorEstimado(r.horaEntrada, final);
                      return (
                        <tr key={r._id}>
                          <td>{r.puesto?.numero || '—'}<small>{r.puesto?.nivel || ''}</small></td>
                          <td>{r.usuario?.nombre || r.usuario?.email || '—'}</td>
                          <td><strong>{r.placa}</strong></td>
                          <td>{duracion(r.horaEntrada, final)}<small>Entrada: {fechaHora(r.horaEntrada)}</small></td>
                          <td>$2.000/h<br /><strong>{pesos(total)}</strong></td>
                          <td><span className={`mall-status mall-${r.estadoPago}`}>{ESTADO_TEXTO[r.estadoPago] || 'Pendiente'}</span></td>
                          <td><span className="mall-status mall-vehicle">{ESTADO_TEXTO[r.estadoVehiculo] || (finalizado ? 'En proceso de salida' : 'Ocupado')}</span></td>
                          <td>{r.estadoPago === 'pagado' && r.estadoVehiculo === 'en_proceso_salida'
                            ? <button className="mall-button mall-button-small" disabled={!!accion} onClick={() => registrarSalida(r)}>Registrar salida</button>
                            : <span className="mall-muted">{finalizado ? 'Esperando pago / salida' : 'Servicio activo'}</span>}</td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            )}
          </section>

          <section className="mall-panel-card">
            <div className="mall-section-heading">
              <div><h2>Gestión de puestos</h2><p>Un puesto con vehículo no se puede retirar ni poner en mantenimiento.</p></div>
              <Link className="mall-link" to="/parqueaderos">Ver mapa en vivo</Link>
            </div>
            <form className="mall-add-form" onSubmit={agregarPuesto}>
              <label>Sede
                <select value={parqueaderoId} onChange={(e) => setParqueaderoId(e.target.value)}>
                  {datos.parqueaderos.map((sede) => <option key={sede._id} value={sede._id}>{sede.nombre}</option>)}
                </select>
              </label>
              <label>Identificación del nuevo puesto
                <input value={numeroPuesto} onChange={(e) => setNumeroPuesto(e.target.value)} placeholder="Ej. P-203" maxLength={20} required />
              </label>
              <button className="mall-button" disabled={!!accion || !datos.parqueaderos.length}>Agregar puesto</button>
            </form>
            <div className="mall-add-form mall-filtros">
              <label>Buscar puesto o sede
                <input value={buscarPuesto} onChange={(e) => setBuscarPuesto(e.target.value)} placeholder="Ej. P-02" />
              </label>
              <label>Filtrar por estado
                <select value={estadoPuesto} onChange={(e) => setEstadoPuesto(e.target.value)}>
                  <option value="todos">Todos</option>
                  <option value="libre">Disponibles</option>
                  <option value="reservado">Apartados</option>
                  <option value="ocupado">Ocupados</option>
                  <option value="mantenimiento">Mantenimiento</option>
                </select>
              </label>
            </div>
            <div className="mall-table-wrap">
              <table className="mall-table">
                <thead><tr><th>Puesto</th><th>Sede / nivel</th><th>Estado</th><th>Acciones</th></tr></thead>
                <tbody>
                  {puestosFiltrados.map((p) => (
                    <tr key={p._id}>
                      <td><strong>{p.numero}</strong></td>
                      <td>{datos.parqueaderos.find((s) => s._id === p.parqueaderoId)?.nombre || '—'}<small>{p.nivel}</small></td>
                      <td><span className={`mall-status mall-${p.estado}`}>{ESTADO_TEXTO[p.estado] || p.estado}</span></td>
                      <td className="mall-actions">
                        {['libre', 'mantenimiento'].includes(p.estado) && (
                          <button disabled={!!accion} onClick={() => alternarMantenimiento(p)}>
                            {p.estado === 'mantenimiento' ? 'Habilitar' : 'Mantenimiento'}
                          </button>
                        )}
                        {p.estado === 'libre' && <button className="mall-danger" disabled={!!accion} onClick={() => retirarPuesto(p)}>Retirar</button>}
                      </td>
                    </tr>
                  ))}
                  {!puestosFiltrados.length && <tr><td colSpan="4">No hay puestos para este filtro.</td></tr>}
                </tbody>
              </table>
            </div>
          </section>
          <p className="mall-admin-footer">Los pagos quedan pendientes hasta revisión manual. El administrador registra la salida física para liberar el espacio.</p>
        </>
      )}
    </main>
  );
}

function Kpi({ label, value, tono = '' }) {
  return <article className={`mall-kpi ${tono}`}><span>{label}</span><strong>{value}</strong></article>;
}
