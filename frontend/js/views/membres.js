import { apiRequest } from '../api.js';
import { esc, formatFcfa, icons, openModal, todayIso, toast } from '../utils.js';

export async function renderMembres(container) {
  let statut = 'actif';
  let typeFilter = ''; // '' | 'bureau' | 'simple'
  let searchQuery = '';

  async function load() {
    const res = await apiRequest('membres', { query: { statut, type: typeFilter, q: searchQuery } });
    const { membres, counts } = res.data;

    const listHtml = membres.length ? membres.map((m) => `
      <div class="list-row clickable" data-mid="${m.id}">
        <div class="row-main">
          <div class="gap-8" style="flex-wrap:wrap;">
            <span class="row-title">${esc(m.nom_complet)}</span>
            <span class="badge ${m.type_membre === 'bureau' ? 'badge-sand' : 'badge-closed'}" style="font-size:11px;padding:2px 8px;">
              ${m.type_membre === 'bureau' ? esc(m.role_bureau ? `Bureau · ${m.role_bureau}` : 'Bureau') : 'Simple'}
            </span>
          </div>
          <div class="row-sub">${esc(m.telephone || 'Sans téléphone')}${m.quartier ? ` · ${esc(m.quartier)}` : ''}</div>
        </div>
        <div class="row-amount" style="text-align:right;">
          <div>${formatFcfa(m.total_cotise_fcfa)}<small>FCFA</small></div>
          <div class="muted" style="font-size:11.5px;font-weight:500;">${m.nb_cotisations} cotis.</div>
        </div>
      </div>
    `).join('') : `<div class="empty-state">Aucun membre trouvé.</div>`;

    container.innerHTML = `
      <div class="flex-between mb-16">
        <h1 style="margin:0;font-size:24px;font-weight:800;letter-spacing:-0.02em;">Membres</h1>
        <button class="btn btn-primary btn-sm" id="btn-add-membre">+ Ajouter</button>
      </div>

      <div class="tab-pills">
        <button class="tab-pill ${statut === 'actif' && typeFilter === '' ? 'active' : ''}" data-statut="actif" data-type="">Actifs (${counts.actifs})</button>
        <button class="tab-pill ${statut === 'actif' && typeFilter === 'bureau' ? 'active' : ''}" data-statut="actif" data-type="bureau">Bureau (${counts.bureau ?? 0})</button>
        <button class="tab-pill ${statut === 'actif' && typeFilter === 'simple' ? 'active' : ''}" data-statut="actif" data-type="simple">Simples (${counts.simple ?? 0})</button>
        <button class="tab-pill ${statut === 'archive' ? 'active' : ''}" data-statut="archive" data-type="">Archivés (${counts.archives})</button>
      </div>

      <div class="search-box">
        ${icons.search}
        <input type="text" id="mem-search" value="${esc(searchQuery)}" placeholder="Rechercher par nom, téléphone ou quartier…" />
      </div>

      <div class="list-card">${listHtml}</div>
    `;

    container.querySelector('#btn-add-membre').addEventListener('click', () => openMemberFormModal(null, load));
    container.querySelectorAll('.tab-pill').forEach((b) => {
      b.addEventListener('click', () => {
        statut = b.dataset.statut;
        typeFilter = b.dataset.type || '';
        load();
      });
    });

    let timer;
    container.querySelector('#mem-search').addEventListener('input', (e) => {
      clearTimeout(timer);
      searchQuery = e.target.value;
      timer = setTimeout(() => load(), 200);
    });

    container.querySelectorAll('.list-row[data-mid]').forEach((row) => {
      row.addEventListener('click', () => {
        const m = membres.find((x) => String(x.id) === row.dataset.mid);
        if (m) openMemberFormModal(m, load);
      });
    });
  }

  try {
    await load();
  } catch (err) {
    container.innerHTML = `<div class="card empty-state">${esc(err.message)}</div>`;
  }
}

function openMemberFormModal(membre, onSaved) {
  const isEdit = Boolean(membre);
  const currentType = membre?.type_membre === 'bureau' ? 'bureau' : 'simple';
  openModal(isEdit ? 'Modifier le membre' : 'Nouveau membre', `
    <form id="member-form">
      <div class="field">
        <label>Nom complet</label>
        <input class="input" name="nom_complet" value="${esc(membre?.nom_complet || '')}" placeholder="Ex : Awa Diallo" required />
      </div>
      <div class="field">
        <label>Type de membre</label>
        <select class="select" name="type_membre" id="mem-type-select">
          <option value="simple" ${currentType === 'simple' ? 'selected' : ''}>Membre simple</option>
          <option value="bureau" ${currentType === 'bureau' ? 'selected' : ''}>Membre du bureau</option>
        </select>
      </div>
      <div class="field" id="role-bureau-field" style="display:${currentType === 'bureau' ? 'block' : 'none'};">
        <label>Rôle dans le bureau</label>
        <input class="input" name="role_bureau" value="${esc(membre?.role_bureau || '')}" placeholder="Ex : Amiir, Da’hwa et Pédagogie, Trésorier…" list="roles-bureau-list" />
        <datalist id="roles-bureau-list">
          <option value="Amiir"></option>
          <option value="Vice-Amiir"></option>
          <option value="Da’hwa et Pédagogie"></option>
          <option value="Commission sociale"></option>
          <option value="Secrétaire général"></option>
          <option value="Secrétaire général adjoint"></option>
          <option value="Trésorier"></option>
          <option value="Trésorier adjoint"></option>
          <option value="Commissaire aux comptes"></option>
          <option value="Chargé de communication"></option>
          <option value="Chargé d’organisation"></option>
          <option value="Conseiller"></option>
        </datalist>
      </div>
      <div class="field">
        <label>Téléphone</label>
        <input class="input" name="telephone" value="${esc(membre?.telephone || '')}" placeholder="77 000 00 00" />
      </div>
      <div class="form-row-2">
        <div class="field">
          <label>Quartier / Section</label>
          <input class="input" name="quartier" value="${esc(membre?.quartier || '')}" placeholder="Ex : Médina" />
        </div>
        <div class="field">
          <label>Inscription</label>
          <input class="input" type="date" name="date_inscription" value="${esc(membre?.date_inscription || todayIso())}" />
        </div>
      </div>
      <button class="btn btn-primary btn-block" type="submit">${isEdit ? 'Enregistrer' : 'Ajouter le membre'}</button>
    </form>
    ${isEdit ? `
      <div class="mt-12">
        <button class="btn btn-soft btn-block" id="btn-toggle-archive">
          ${membre.statut === 'actif' ? 'Archiver ce membre' : 'Réactiver ce membre'}
        </button>
      </div>
    ` : ''}
  `, (body, close) => {
    const typeSel = body.querySelector('#mem-type-select');
    const roleField = body.querySelector('#role-bureau-field');
    typeSel.addEventListener('change', () => {
      roleField.style.display = typeSel.value === 'bureau' ? 'block' : 'none';
    });

    body.querySelector('#member-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      try {
        await apiRequest(isEdit ? `membres/${membre.id}` : 'membres', {
          method: isEdit ? 'PUT' : 'POST',
          body: Object.fromEntries(new FormData(e.target).entries()),
        });
        toast(isEdit ? 'Membre mis à jour.' : 'Membre ajouté.');
        close();
        onSaved();
      } catch (err) { toast(err.message, 'error'); }
    });
    body.querySelector('#btn-toggle-archive')?.addEventListener('click', async () => {
      try {
        await apiRequest(`membres/${membre.id}/toggle-archive`, { method: 'POST' });
        toast(membre.statut === 'actif' ? 'Membre archivé.' : 'Membre réactivé.');
        close();
        onSaved();
      } catch (err) { toast(err.message, 'error'); }
    });
  });
}
