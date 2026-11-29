#pragma once

#include <QElapsedTimer>
#include <QHash>
#include <QObject>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

class ActivityManager : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QVariantMap attached READ attached NOTIFY attachedChanged)
    Q_PROPERTY(QString attachedId READ attachedId NOTIFY attachedChanged)
    Q_PROPERTY(QVariantList bubbles READ bubbles NOTIFY bubblesChanged)
    Q_PROPERTY(QStringList bubbleIds READ bubbleIds NOTIFY bubblesChanged)
    Q_PROPERTY(QString expandedId READ expandedId NOTIFY expandedChanged)
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(int maxBubbles READ maxBubbles WRITE setMaxBubbles NOTIFY maxBubblesChanged)
    Q_PROPERTY(int holdMs READ holdMs WRITE setHoldMs NOTIFY holdMsChanged)
    Q_PROPERTY(bool hovered READ hovered WRITE setHovered NOTIFY hoveredChanged)
    Q_PROPERTY(bool dnd READ dnd WRITE setDnd NOTIFY dndChanged)
    Q_PROPERTY(bool allowCritical READ allowCritical WRITE setAllowCritical NOTIFY allowCriticalChanged)

public:
    explicit ActivityManager(QObject* parent = nullptr);

    Q_INVOKABLE void post(const QString& id, const QString& kind, const QVariantMap& fields);
    Q_INVOKABLE void dismiss(const QString& id);
    Q_INVOKABLE void clear();
    Q_INVOKABLE void expand(const QString& id);
    Q_INVOKABLE void collapse();
    Q_INVOKABLE void activate(const QString& id);
    Q_INVOKABLE QVariantMap get(const QString& id) const;

    QVariantMap attached() const;
    QString attachedId() const { return m_attachedId; }
    QVariantList bubbles() const;
    QStringList bubbleIds() const { return m_bubbleIds; }
    QString expandedId() const { return m_expandedId; }
    int count() const { return m_items.size(); }

    int maxBubbles() const { return m_maxBubbles; }
    void setMaxBubbles(int n);
    int holdMs() const { return m_holdMs; }
    void setHoldMs(int ms);
    bool hovered() const { return m_hovered; }
    void setHovered(bool on);
    bool dnd() const { return m_dnd; }
    void setDnd(bool on);
    bool allowCritical() const { return m_allowCritical; }
    void setAllowCritical(bool on);

signals:
    void attachedChanged();
    void bubblesChanged();
    void expandedChanged();
    void countChanged();
    void maxBubblesChanged();
    void holdMsChanged();
    void hoveredChanged();
    void dndChanged();
    void allowCriticalChanged();
    void activated(const QString& id);

private:
    struct Activity {
        QString id, kind, title, subtitle, icon, tint;
        qreal value = -1;
        bool sticky = false;
        bool expandable = false;
        bool critical = false;
        int extra = 0;
        int ttlMs = 0;
        qint64 remaining = 0;
        quint64 seq = 0;
        QVariantList actions;

        int rank() const {
            if (kind == QLatin1String("notification")) return critical ? 4 : 2;
            if (kind == QLatin1String("system")) return 3;
            return 1;
        }
    };

    bool paused() const { return m_hovered || !m_expandedId.isEmpty(); }
    bool eligible(const Activity& a) const;
    QVariantMap toMap(const Activity& a) const;
    qint64 now() const { return m_clock.elapsed(); }

    void advance();
    void expire();
    void schedule();
    void relayout(const QString& touchedId = QString());

    QHash<QString, Activity> m_items;
    QString m_attachedId;
    QStringList m_bubbleIds;
    QString m_expandedId;
    int m_maxBubbles = 2;
    int m_holdMs = 400;
    bool m_hovered = false;
    bool m_dnd = false;
    bool m_allowCritical = false;
    quint64 m_seq = 0;
    qint64 m_last = 0;
    QElapsedTimer m_clock;
    QTimer m_timer;
    bool m_warnedKind = false;
};
