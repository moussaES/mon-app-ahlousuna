const TOKEN_KEY = 'ahlou_suna_token';
const USER_KEY = 'ahlou_suna_user';

export function getApiBase() {
  // Compatible XAMPP (http://localhost/ahlou%20suna/frontend/) et serveur PHP intégré
  const path = window.location.pathname;
  if (path.includes('/frontend')) {
    const root = path.substring(0, path.indexOf('/frontend'));
    return `${root}/backend/api.php?route=`;
  }
  return '../backend/api.php?route=';
}

export function getToken() {
  return localStorage.getItem(TOKEN_KEY) || '';
}

export function getStoredUser() {
  try {
    return JSON.parse(localStorage.getItem(USER_KEY) || 'null');
  } catch {
    return null;
  }
}

export function setSession(token, user) {
  localStorage.setItem(TOKEN_KEY, token);
  localStorage.setItem(USER_KEY, JSON.stringify(user));
}

export function clearSession() {
  localStorage.removeItem(TOKEN_KEY);
  localStorage.removeItem(USER_KEY);
}

export function buildAuthorizedUrl(route, extraParams = {}) {
  const token = encodeURIComponent(getToken());
  const params = new URLSearchParams({ token, ...extraParams });
  return `${getApiBase()}${route}&${params.toString()}`;
}

export async function apiRequest(route, { method = 'GET', body = null, query = null } = {}) {
  let url = `${getApiBase()}${route}`;
  if (query && typeof query === 'object') {
    const qs = new URLSearchParams(
      Object.entries(query).filter(([, v]) => v !== undefined && v !== null && v !== '')
    ).toString();
    if (qs) url += `&${qs}`;
  }

  const headers = { Accept: 'application/json' };
  const token = getToken();
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }
  if (body !== null) {
    headers['Content-Type'] = 'application/json';
  }

  const res = await fetch(url, {
    method,
    headers,
    body: body !== null ? JSON.stringify(body) : undefined,
  });

  let payload;
  try {
    payload = await res.json();
  } catch {
    throw new Error(`Réponse invalide du serveur (HTTP ${res.status}).`);
  }

  if (res.status === 401 && route !== 'auth/login') {
    clearSession();
    window.dispatchEvent(new CustomEvent('auth:expired'));
    throw new Error(payload.error || 'Session expirée.');
  }

  if (!res.ok || payload.ok === false) {
    throw new Error(payload.error || `Erreur serveur (HTTP ${res.status}).`);
  }

  return payload;
}
