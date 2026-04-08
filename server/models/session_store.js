const sessions = new Map();

module.exports = {
  get: (id) => sessions.get(id),
  set: (id, session) => sessions.set(id, session),
  getAll: () => Array.from(sessions.values()),
  delete: (id) => sessions.delete(id),
};
