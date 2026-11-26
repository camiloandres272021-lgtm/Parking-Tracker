import { useState } from 'react';
import { Link } from 'react-router-dom';
import './AccionPuestoModal.css';

// Ventana emergente que reemplaza los antiguos window.prompt / window.confirm.
// `modal` = { tipo, puesto, registro?, rol?, error? }
// tipos: 'visitante' | 'cliente' | 'entrada' | 'ocupado' | 'reservado' | 'mantenimiento'
export default function AccionPuestoModal({ modal, parqueaderoId, onCerrar, onConfirmarEntrada }) {
  const [placa, setPlaca] = useState('');
  const [enviando, setEnviando] = useState(false);

  if (!modal) return null;

  const { tipo, puesto, registro, rol, error } = modal;
  const volver = encodeURIComponent(`/dashboard/${parqueaderoId}`);

  async function enviarEntrada(evento) {
    evento.preventDefault();
    if (!placa.trim()) return;
    setEnviando(true);
    await onConfirmarEntrada(puesto, placa);
    setEnviando(false);
  }

  return (
    <div className="modal-fondo" onClick={onCerrar} role="presentation">
      <div className="modal-caja" onClick={(e) => e.stopPropagation()} role="dialog" aria-modal="true">
        <button className="modal-cerrar" onClick={onCerrar} aria-label="Cerrar">×</button>

        {tipo === 'visitante' && (
          <>
            <h2>Puesto {puesto.numero}</h2>
            <p className={`modal-estado ${puesto.estado === 'libre' ? 'libre' : 'ocupado'}`}>
              {puesto.estado === 'libre' ? '🟢 Libre ahora' : '🔴 Ocupado'}
            </p>
            <p className="modal-texto">
              Para registrar una entrada o una salida necesitas iniciar sesión. Solo te lo pedimos ahora,
              cuando ya elegiste el puesto.
            </p>
            <div className="modal-botones">
              <Link className="modal-boton-primario" to={`/acceso?modo=login&volver=${volver}`}>Iniciar sesión</Link>
              <Link className="modal-boton-secundario" to={`/acceso?modo=registro&volver=${volver}`}>Crear cuenta</Link>
            </div>
          </>
        )}

        {tipo === 'cliente' && (
          <>
            <h2>Puesto {puesto.numero}</h2>
            <p className={`modal-estado ${puesto.estado === 'libre' ? 'libre' : 'ocupado'}`}>
              {puesto.estado === 'libre' ? '🟢 Libre ahora' : '🔴 Ocupado'}
            </p>
            <p className="modal-texto">
              Esta vista es de solo lectura para clientes. Usa la app Flutter para apartar un puesto,
              consultar tu servicio y solicitar la revisión del pago.
            </p>
            <div className="modal-botones">
              <button className="modal-boton-primario" onClick={onCerrar}>Entendido</button>
            </div>
          </>
        )}

        {(tipo === 'reservado' || tipo === 'mantenimiento') && (
          <>
            <h2>Puesto {puesto.numero}</h2>
            <p className="modal-estado ocupado">
              {tipo === 'reservado' ? '🟡 Apartado' : '⚙️ En mantenimiento'}
            </p>
            <p className="modal-texto">
              {tipo === 'reservado'
                ? 'Este puesto está apartado por un cliente. No se puede reasignar desde el panel del personal.'
                : 'Este puesto está fuera de servicio y no se puede asignar.'}
            </p>
            <div className="modal-botones">
              <button className="modal-boton-primario" onClick={onCerrar}>Entendido</button>
            </div>
          </>
        )}

        {tipo === 'entrada' && (
          <form onSubmit={enviarEntrada}>
            <h2>Registrar entrada</h2>
            <p className="modal-texto">Puesto <strong>{puesto.numero}</strong> · {puesto.zona}</p>
            <label className="modal-label" htmlFor="placa-entrada">Placa del vehículo</label>
            <input
              id="placa-entrada"
              className="modal-input"
              type="text"
              placeholder="ABC123"
              value={placa}
              onChange={(e) => setPlaca(e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, ''))}
              maxLength={7}
              autoFocus
              autoComplete="off"
            />
            {error && <p className="modal-error">{error}</p>}
            <div className="modal-botones">
              <button type="submit" className="modal-boton-primario" disabled={enviando || placa.length < 5}>
                {enviando ? 'Registrando...' : 'Confirmar entrada'}
              </button>
              <button type="button" className="modal-boton-secundario" onClick={onCerrar}>Cancelar</button>
            </div>
          </form>
        )}

        {tipo === 'ocupado' && (
          <>
            <h2>Puesto ocupado</h2>
            <p className="modal-texto">Puesto <strong>{puesto.numero}</strong></p>
            <div className="modal-datos">
              <div><span>Placa</span><strong>{registro.placa}</strong></div>
              <div><span>Vehículo</span><strong>{registro.estadoVehiculo === 'en_proceso_salida' ? 'En proceso de salida' : 'Ocupado'}</strong></div>
              <div><span>Pago</span><strong>{registro.estadoPago || 'Pendiente'}</strong></div>
            </div>
            <p className="modal-texto">
              El pago se valida en el panel administrativo. El puesto solo se libera al registrar la salida física.
            </p>
            <div className="modal-botones">
              {rol === 'admin' && <Link className="modal-boton-primario" to="/admin">Abrir panel</Link>}
              <button className="modal-boton-secundario" onClick={onCerrar}>Cerrar</button>
            </div>
          </>
        )}
      </div>
    </div>
  );
}
