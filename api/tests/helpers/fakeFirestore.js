// A small in-memory stand-in for the parts of the Firestore Admin SDK the
// API uses: doc/collection refs, where/orderBy/limit queries, batches,
// transactions (reads must come before writes, like real Firestore) and
// recursiveDelete.

const clone = (v) => structuredClone(v);
const parentOf = (path) => path.slice(0, path.lastIndexOf('/'));

let autoId = 0;
const nextId = () => `auto${String(++autoId).padStart(6, '0')}`;

function snapshot(db, ref) {
  const stored = db.store.get(ref.path);
  return {
    id: ref.id,
    ref,
    exists: stored !== undefined,
    data: () => (stored === undefined ? undefined : clone(stored)),
  };
}

class DocRef {
  constructor(db, path) {
    this._db = db;
    this.path = path;
    this.id = path.slice(path.lastIndexOf('/') + 1);
  }

  collection(name) {
    return new CollectionRef(this._db, `${this.path}/${name}`);
  }

  async get() {
    return snapshot(this._db, this);
  }

  async set(data, options) {
    this._db._set(this.path, data, options);
  }

  async update(data) {
    this._db._update(this.path, data);
  }

  async delete() {
    this._db.store.delete(this.path);
  }
}

const OPS = {
  '==': (a, b) => a === b,
  '!=': (a, b) => a !== b,
  '<': (a, b) => a < b,
  '<=': (a, b) => a <= b,
  '>': (a, b) => a > b,
  '>=': (a, b) => a >= b,
  'array-contains': (a, b) => Array.isArray(a) && a.includes(b),
  in: (a, b) => b.includes(a),
};

class Query {
  constructor(db, path, filters = [], order = [], max = null) {
    this._db = db;
    this.path = path;
    this._filters = filters;
    this._order = order;
    this._max = max;
  }

  where(field, op, value) {
    if (!OPS[op]) throw new Error(`fake firestore: unsupported op ${op}`);
    return new Query(this._db, this.path, [...this._filters, { field, op, value }], this._order, this._max);
  }

  orderBy(field, direction = 'asc') {
    return new Query(this._db, this.path, this._filters, [...this._order, { field, direction }], this._max);
  }

  limit(n) {
    return new Query(this._db, this.path, this._filters, this._order, n);
  }

  async get() {
    let docs = [];
    for (const [path, data] of this._db.store) {
      if (parentOf(path) !== this.path) continue;
      if (this._filters.every((f) => OPS[f.op](data[f.field], f.value))) {
        docs.push(snapshot(this._db, new DocRef(this._db, path)));
      }
    }
    for (const { field, direction } of [...this._order].reverse()) {
      docs.sort((a, b) => {
        const x = a.data()[field];
        const y = b.data()[field];
        const cmp = x < y ? -1 : x > y ? 1 : 0;
        return direction === 'desc' ? -cmp : cmp;
      });
    }
    if (this._max !== null) docs = docs.slice(0, this._max);
    return { docs, empty: docs.length === 0, size: docs.length, forEach: (fn) => docs.forEach(fn) };
  }
}

class CollectionRef extends Query {
  doc(id) {
    return new DocRef(this._db, `${this.path}/${id ?? nextId()}`);
  }

  async add(data) {
    const ref = this.doc();
    await ref.set(data);
    return ref;
  }
}

class WriteQueue {
  constructor(db) {
    this._db = db;
    this._ops = [];
  }

  set(ref, data, options) {
    this._ops.push(() => this._db._set(ref.path, data, options));
    return this;
  }

  update(ref, data) {
    this._ops.push(() => this._db._update(ref.path, data));
    return this;
  }

  delete(ref) {
    this._ops.push(() => this._db.store.delete(ref.path));
    return this;
  }

  _apply() {
    // Apply to a copy first so a failing write leaves nothing half-done.
    const backup = new Map(this._db.store);
    try {
      this._ops.forEach((op) => op());
    } catch (err) {
      this._db.store = backup;
      throw err;
    }
  }
}

class Batch extends WriteQueue {
  async commit() {
    this._apply();
  }
}

class Transaction extends WriteQueue {
  async get(ref) {
    if (this._ops.length > 0) {
      throw new Error('Firestore transactions require all reads to be executed before all writes.');
    }
    if (ref instanceof Query) return ref.get();
    return snapshot(this._db, ref);
  }
}

export class FakeFirestore {
  constructor() {
    this.store = new Map();
  }

  collection(path) {
    return new CollectionRef(this, path);
  }

  doc(path) {
    return new DocRef(this, path);
  }

  batch() {
    return new Batch(this);
  }

  async runTransaction(fn) {
    const tx = new Transaction(this);
    const result = await fn(tx);
    tx._apply();
    return result;
  }

  async recursiveDelete(ref) {
    const prefix = `${ref.path}/`;
    for (const path of [...this.store.keys()]) {
      if (path === ref.path || path.startsWith(prefix)) this.store.delete(path);
    }
  }

  _set(path, data, options) {
    const value = options?.merge ? { ...(this.store.get(path) ?? {}), ...clone(data) } : clone(data);
    this.store.set(path, value);
  }

  _update(path, data) {
    if (!this.store.has(path)) {
      const err = new Error(`No document to update: ${path}`);
      err.code = 5;
      throw err;
    }
    this.store.set(path, { ...this.store.get(path), ...clone(data) });
  }

  // Test helper: plain data of every doc directly under a collection path.
  list(collectionPath) {
    return [...this.store.entries()]
      .filter(([path]) => parentOf(path) === collectionPath)
      .map(([path, data]) => ({ id: path.slice(path.lastIndexOf('/') + 1), ...clone(data) }));
  }

  read(path) {
    const data = this.store.get(path);
    return data === undefined ? undefined : clone(data);
  }
}
