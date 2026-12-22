import { apiRequest } from '../api.js';
import { esc, formatDateFr, formatFcfa, icons, todayIso, toast } from '../utils.js';

export async function renderSoutienForm(container, params, navigate) {
  container.innerHTML = `<div class="boot-loader" style="min-height:40vh;"><div class="spinner"></div></div>`;
  try {
    const [evtRes, memRes] = await Promise.all([
      apiRequest('evenements'),
      apiRequest('membres', { query: { statut: 'actif' } }),
    ]);

    const openEvts = evtRes.data.evenements.filter((e) => e.statut === 'ouvert');
    const membres = memRes.data.membres;

    if (!openEvts.length) {
      container.innerHTML = `
        <div class="sub-header">
          <button class="sub-header-back" id="close-s">${icons.close}</button>
          <h1>Nouveau soutien</h1>
        </div>
        <div class="card empty-state">Aucun événement ouvert. Créez ou rouvrez un événement d’abord.</div>`;
      container.querySelector('#close-s').addEventListener('click', () => navigate('home'));
      return;
    }

    let selectedEvtId = Number(params.get('evenement_id')) || openEvts[0].id;
    let typeSoutien = 'argent';
    let selectedMode = 'especes';

    function render() {
      const currentEvt = openEvts.find((e) => e.id === selectedEvtId) || openEvts[0];
      container.innerHTML = `
        <div class="sub-header">
          <button class="sub-header-back" id="close-s" aria-label="Fermer">${icons.close}</button>
          <h1>Nouveau soutien</h1>
        </div>

        <div class="sand-banner">
          <div>
            <div class="label">Total de l’événement</div>
            <div class="amount">${formatFcfa(currentEvt.total_argent_fcfa)} FCFA</div>
          </div>
          <div class="meta">${currentEvt.nb_soutiens} soutiens<br/>déjà saisis</div>
        </div>

        <div class="segmented" id="type-toggle">
          <button type="button" data-type="argent" class="${typeSoutien === 'argent' ? 'active' : ''}">En argent</button>
          <button type="button" data-type="nature" class="${typeSoutien === 'nature' ? 'active' : ''}">En nature</button>
        </div>

        <form id="soutien-form" class="card" style="padding:20px;">
          <div class="field">
            <label for="s-evt">Événement</label>
            <select class="select" id="s-evt" name="evenement_id">
              ${openEvts.map((e) => `<option value="${e.id}" ${e.id === selectedEvtId ? 'selected' : ''}>${esc(e.nom)} · ${formatDateFr(e.date_evenement, false)}</option>`).join('')}
            </select>
          </div>

          <div class="field" id="donor-name-field">
            <label for="s-nom">Nom du donateur</label>
            <input class="input" id="s-nom" name="nom_donateur" placeholder="Ex : Cheikh Gueye" list="membres-datalist" />
            <datalist id="membres-datalist">
              ${membres.map((m) => `<option value="${esc(m.nom_complet)}"></option>`).join('')}
            </datalist>
          </div>

          <label class="check-row">
            <input type="checkbox" id="s-est-membre" />
            Membre de l’association
          </label>
          <label class="check-row">
            <input type="checkbox" id="s-anonyme" />
            Donateur anonyme
          </label>

          ${typeSoutien === 'argent' ? `
            <div class="field mt-12">
              <label for="s-montant">Montant (FCFA)</label>
              <input class="input input-amount" id="s-montant" name="montant_fcfa" type="number" inputmode="numeric" min="1" placeholder="5 000" required />
            </div>

            <div class="field">
              <label>Mode de paiement</label>
              <div class="radio-cards" id="s-mode-cards">
                <button type="button" class="radio-card ${selectedMode === 'especes' ? 'active' : ''}" data-mode="especes"><span class="radio-dot"></span>Espèces</button>
                <button type="button" class="radio-card ${selectedMode === 'wave' ? 'active' : ''}" data-mode="wave"><span class="radio-dot"></span>Wave</button>
                <button type="button" class="radio-card ${selectedMode === 'orange_money' ? 'active' : ''}" data-mode="orange_money"><span class="radio-dot"></span>Orange M.</button>
              </div>
            </div>

            <div class="form-row-2">
              <div class="field">
                <label for="s-ref">Référence (Wave/OM)</label>
                <input class="input" id="s-ref" name="reference_transaction" placeholder="Facultatif" />
              </div>
              <div class="field">
                <label for="s-tel">Téléphone</label>
                <input class="input" id="s-tel" name="telephone" placeholder="77 000 00 00" />
              </div>
            </div>
          ` : `
            <div class="field mt-12">
              <label for="s-nature">Nature du don</label>
              <input class="input" id="s-nature" name="nature_don" placeholder="Ex : Sacs de riz, mouton, chaises…" required />
            </div>
            <div class="form-row-2">
              <div class="field">
                <label for="s-qte">Quantité</label>
                <input class="input" id="s-qte" name="quantite" placeholder="Ex : 2 sacs, 1 mouton" />
              </div>
              <div class="field">
                <label for="s-val">Valeur estimée (FCFA)</label>
                <input class="input" id="s-val" name="valeur_estimee_fcfa" type="number" min="0" placeholder="Facultatif" />
              </div>
            </div>
            <p class="muted text-sm" style="margin:0 0 8px;">Ce don en nature sera listé séparément et n’entrera pas dans le total en argent.</p>
          `}

          <input type="hidden" name="date_soutien" value="${todayIso()}" />

          <button class="btn btn-primary btn-block mt-16" type="submit" id="btn-save-soutien">Enregistrer le soutien</button>
          <div style="text-align:center;margin-top:8px;">
            <button class="btn-text" type="button" id="btn-save-soutien-another">Enregistrer et en saisir un autre</button>
          </div>
        </form>
      `;

      container.querySelector('#close-s').addEventListener('click', () => navigate('home'));
      container.querySelector('#s-evt').addEventListener('change', (e) => {
        selectedEvtId = Number(e.target.value);
        render();
      });
      container.querySelectorAll('#type-toggle button').forEach((b) => {
        b.addEventListener('click', () => {
          typeSoutien = b.dataset.type;
          render();
        });
      });

      const anonymeCb = container.querySelector('#s-anonyme');
      const nomField = container.querySelector('#donor-name-field');
      anonymeCb.addEventListener('change', () => {
        nomField.style.opacity = anonymeCb.checked ? '0.45' : '1';
        container.querySelector('#s-nom').disabled = anonymeCb.checked;
      });

      container.querySelectorAll('#s-mode-cards .radio-card').forEach((c) => {
        c.addEventListener('click', () => {
          selectedMode = c.dataset.mode;
          container.querySelectorAll('#s-mode-cards .radio-card').forEach((x) => x.classList.toggle('active', x === c));
        });
      });

      async function submit(stayOnPage) {
        const anonyme = anonymeCb.checked;
        const estMembre = container.querySelector('#s-est-membre').checked;
        const nom = container.querySelector('#s-nom').value.trim();
        const body = {
          evenement_id: selectedEvtId,
          type_soutien: typeSoutien,
          anonyme,
          est_membre: estMembre,
          nom_donateur: nom,
          date_soutien: todayIso(),
        };

        if (typeSoutien === 'argent') {
          body.montant_fcfa = Number(container.querySelector('#s-montant').value);
          body.mode_paiement = selectedMode;
          body.reference_transaction = container.querySelector('#s-ref').value.trim();
          body.telephone = container.querySelector('#s-tel').value.trim();
          if (!body.montant_fcfa || body.montant_fcfa <= 0) {
            toast('Saisissez un montant valide.', 'error');
            return;
          }
        } else {
          body.nature_don = container.querySelector('#s-nature').value.trim();
          body.quantite = container.querySelector('#s-qte').value.trim();
          body.valeur_estimee_fcfa = container.querySelector('#s-val').value || null;
          if (!body.nature_don) {
            toast('Décrivez la nature du don.', 'error');
            return;
          }
        }

        const btn = container.querySelector('#btn-save-soutien');
        btn.disabled = true;
        try {
          await apiRequest('soutiens', { method: 'POST', body });
          toast('Soutien enregistré !');
          if (stayOnPage) {
            // Rafraîchir le total affiché dans le bandeau crème
            const refreshed = await apiRequest('evenements');
            const updatedEvt = refreshed.data.evenements.find((x) => x.id === selectedEvtId);
            if (updatedEvt) {
              const idx = openEvts.findIndex((x) => x.id === selectedEvtId);
              if (idx >= 0) openEvts[idx] = updatedEvt;
            }
            render();
          } else {
            navigate(`evenements/${selectedEvtId}`);
          }
        } catch (err) {
          toast(err.message, 'error');
          btn.disabled = false;
        }
      }

      container.querySelector('#soutien-form').addEventListener('submit', (e) => {
        e.preventDefault();
        submit(false);
      });
      container.querySelector('#btn-save-soutien-another').addEventListener('click', () => submit(true));
    }

    render();
  } catch (err) {
    container.innerHTML = `<div class="card empty-state">${esc(err.message)}</div>`;
  }
}
