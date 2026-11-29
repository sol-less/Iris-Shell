#include "ActivityManager.h"

#include <algorithm>

#include <QDebug>

ActivityManager::ActivityManager(QObject* parent) : QObject(parent) {
    m_clock.start();
    m_timer.setSingleShot(true);
    connect(&m_timer, &QTimer::timeout, this, [this] {
        advance();
        expire();
        schedule();
    });
}

bool ActivityManager::eligible(const Activity& a) const {
    if (m_dnd && a.kind == QLatin1String("notification") && !(a.critical && m_allowCritical)) return false;
    return true;
}

QVariantMap ActivityManager::toMap(const Activity& a) const {
    QVariantMap m;
    m["id"] = a.id;
    m["kind"] = a.kind;
    m["title"] = a.title;
    m["subtitle"] = a.subtitle;
    m["icon"] = a.icon;
    m["tint"] = a.tint;
    m["value"] = a.value;
    m["sticky"] = a.sticky;
    m["expandable"] = a.expandable;
    m["critical"] = a.critical;
    m["extra"] = a.extra;
    m["ttlMs"] = a.ttlMs;
    m["actions"] = a.actions;
    m["rank"] = a.rank();
    return m;
}

QVariantMap ActivityManager::attached() const {
    const auto it = m_items.constFind(m_attachedId);
    return it == m_items.constEnd() ? QVariantMap() : toMap(*it);
}

QVariantList ActivityManager::bubbles() const {
    QVariantList out;
    for (const QString& id : m_bubbleIds) {
        const auto it = m_items.constFind(id);
        if (it != m_items.constEnd()) out.append(toMap(*it));
    }
    return out;
}

QVariantMap ActivityManager::get(const QString& id) const {
    const auto it = m_items.constFind(id);
    return it == m_items.constEnd() ? QVariantMap() : toMap(*it);
}

void ActivityManager::advance() {
    const qint64 t = now();
    const qint64 dt = t - m_last;
    m_last = t;
    if (dt <= 0 || paused()) return;
    for (auto it = m_items.begin(); it != m_items.end(); ++it) {
        if (it->ttlMs > 0) it->remaining -= dt;
    }
}

void ActivityManager::expire() {
    if (paused()) return;
    QStringList gone;
    for (auto it = m_items.constBegin(); it != m_items.constEnd(); ++it) {
        if (it->ttlMs > 0 && it->remaining <= 0) gone << it.key();
    }
    if (gone.isEmpty()) return;
    const int before = m_items.size();
    for (const QString& id : gone) m_items.remove(id);
    if (!m_expandedId.isEmpty() && !m_items.contains(m_expandedId)) {
        m_expandedId.clear();
        emit expandedChanged();
    }
    relayout();
    if (m_items.size() != before) emit countChanged();
}

void ActivityManager::schedule() {
    m_timer.stop();
    if (paused()) return;
    qint64 next = -1;
    for (auto it = m_items.constBegin(); it != m_items.constEnd(); ++it) {
        if (it->ttlMs <= 0) continue;
        if (next < 0 || it->remaining < next) next = it->remaining;
    }
    if (next < 0) return;
    m_timer.start(int(std::max<qint64>(1, next)));
}

void ActivityManager::relayout(const QString& touchedId) {
    QVector<const Activity*> order;
    for (auto it = m_items.constBegin(); it != m_items.constEnd(); ++it) {
        if (eligible(*it)) order.push_back(&*it);
    }
    std::sort(order.begin(), order.end(), [](const Activity* x, const Activity* y) {
        if (x->rank() != y->rank()) return x->rank() > y->rank();
        return x->seq > y->seq;
    });

    if (!m_expandedId.isEmpty()) {
        const auto it = m_items.constFind(m_expandedId);
        if (it == m_items.constEnd() || !eligible(*it)) {
            m_expandedId.clear();
            emit expandedChanged();
            schedule();
        }
    }

    QString attached;
    if (!m_expandedId.isEmpty()) attached = m_expandedId;
    else if (!order.isEmpty()) attached = order.first()->id;

    QStringList bubbles;
    for (const Activity* a : order) {
        if (a->id == attached) continue;
        if (bubbles.size() >= m_maxBubbles) break;
        bubbles << a->id;
    }

    const bool attachedMoved = attached != m_attachedId || (!touchedId.isEmpty() && touchedId == attached);
    const bool bubblesMoved = bubbles != m_bubbleIds || (!touchedId.isEmpty() && bubbles.contains(touchedId));

    m_attachedId = attached;
    m_bubbleIds = bubbles;
    if (attachedMoved) emit attachedChanged();
    if (bubblesMoved) emit bubblesChanged();
}

void ActivityManager::post(const QString& id, const QString& kind, const QVariantMap& f) {
    if (id.isEmpty()) return;
    if (kind != QLatin1String("media") && kind != QLatin1String("notification") && kind != QLatin1String("system")) {
        if (!m_warnedKind) {
            m_warnedKind = true;
            qWarning() << "ActivityManager: unknown kind" << kind;
        }
        return;
    }

    advance();
    const int before = m_items.size();

    Activity a;
    a.id = id;
    a.kind = kind;
    a.title = f.value("title").toString();
    a.subtitle = f.value("subtitle").toString();
    a.icon = f.value("icon").toString();
    a.tint = f.value("tint").toString();
    a.value = f.contains("value") ? f.value("value").toDouble() : -1.0;
    a.sticky = f.value("sticky").toBool();
    a.expandable = f.value("expandable").toBool();
    a.critical = f.value("critical").toBool();
    a.extra = f.value("extra").toInt();
    a.actions = f.value("actions").toList();
    const int ttl = f.value("ttlMs").toInt();
    a.ttlMs = (a.sticky || ttl <= 0) ? 0 : std::clamp(ttl, 10, 3600000);
    a.remaining = a.ttlMs;
    a.seq = ++m_seq;

    m_items.insert(id, a);
    relayout(id);
    schedule();
    if (m_items.size() != before) emit countChanged();
}

void ActivityManager::dismiss(const QString& id) {
    if (!m_items.contains(id)) return;
    advance();
    m_items.remove(id);
    if (m_expandedId == id) {
        m_expandedId.clear();
        emit expandedChanged();
    }
    relayout();
    schedule();
    emit countChanged();
}

void ActivityManager::clear() {
    if (m_items.isEmpty()) return;
    advance();
    m_items.clear();
    if (!m_expandedId.isEmpty()) {
        m_expandedId.clear();
        emit expandedChanged();
    }
    relayout();
    schedule();
    emit countChanged();
}

void ActivityManager::expand(const QString& id) {
    const auto it = m_items.constFind(id);
    if (it == m_items.constEnd() || !it->expandable || !eligible(*it) || m_expandedId == id) return;
    advance();
    m_expandedId = id;
    emit expandedChanged();
    relayout(id);
    schedule();
}

void ActivityManager::collapse() {
    if (m_expandedId.isEmpty()) return;
    advance();
    m_expandedId.clear();
    emit expandedChanged();
    relayout();
    schedule();
}

void ActivityManager::activate(const QString& id) {
    if (m_items.contains(id)) emit activated(id);
}

void ActivityManager::setMaxBubbles(int n) {
    n = std::clamp(n, 0, 2);
    if (n == m_maxBubbles) return;
    m_maxBubbles = n;
    emit maxBubblesChanged();
    relayout();
}

void ActivityManager::setHoldMs(int ms) {
    ms = std::clamp(ms, 100, 2000);
    if (ms == m_holdMs) return;
    m_holdMs = ms;
    emit holdMsChanged();
}

void ActivityManager::setHovered(bool on) {
    if (on == m_hovered) return;
    advance();
    m_hovered = on;
    emit hoveredChanged();
    schedule();
}

void ActivityManager::setDnd(bool on) {
    if (on == m_dnd) return;
    m_dnd = on;
    emit dndChanged();
    relayout();
}

void ActivityManager::setAllowCritical(bool on) {
    if (on == m_allowCritical) return;
    m_allowCritical = on;
    emit allowCriticalChanged();
    relayout();
}
