/// Independently generated evaluation fixture. OpenSSL 3.5.9 derived the key
/// from the exact synthetic UTF-8 password. Node 22 sealed these canonical
/// payload bytes with AES-256-GCM and the exact fixed header as AAD.
const recoveryGoldenKeyHex =
    '2dea7126acdf94abeaca0117e72c57873c08a554bb34e4794a06615591fd2413';

/// Canonical cleartext of the single-profile synthetic envelope.
const recoveryGoldenPayload =
    '[1,1893456000000,"golden",[["local_profiles",1,[["golden","Archive profile",null,17,null]]],["projects",0,[]],["categories",0,[]],["tags",0,[]],["tasks",0,[]],["subtasks",0,[]],["task_tags",0,[]],["quantity_units",0,[]],["task_goals",0,[]],["goal_revisions",0,[]],["schedules",0,[]],["schedule_revisions",0,[]],["schedule_segments",0,[]],["scheduled_occurrences",0,[]],["schedule_exceptions",0,[]],["time_sessions",0,[]],["time_segments",0,[]],["time_corrections",0,[]],["goal_progress",0,[]],["occurrence_goal_bindings",0,[]],["reminder_schedule_settings",0,[]],["reminder_occurrence_settings",0,[]]]]';

/// Full envelope with deterministic salt, nonce, ciphertext and tag.
const recoveryGoldenBase64 =
    'Wk1OQoEBAAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGwAAAlopcEFtSAlYUIb2MiILfzbbhcTn'
    'abZxIfY143mADmbf9VEl74krgieIR/tS0cNeJi8MfESGweQ0Yb1qtoxwk31kGQoOyiFTNhqe2VTp'
    'dyiCEPxaV1g+YiGJzBLb31K2oMRdQx2fKeK+/qtB7Nts5zFH+OCoyXBA/AbLnJ/d16i0f4VEpBFS'
    'ltN4OGu3HQCed3vvAdtkSMUYpU7Kb+MzoNEkl0b18vXGZqzLYEC5LehPgVhuwv7y1mTprnGLzc3M'
    'cQz0G8fwBZZ3BC7mAbfF4pQbLgvRGtXQuaBgE+r2YZn5NtiEmcqGRKi5utK7G+lLJsoklLp+NohV'
    '76qTe9UnjEPr04SnCOAuTPy/0Qj7ZhnSAA/a6bhHqcwTs+cmCN0qdrzI1ETJfVpmo9npmwWKeJ62'
    '61U9p+bVu1EpacWxBincnzSOPBuWLG6UAyr4MbTtKjcKlOsxbvDoRI1XEqsJGt7NtoYf/wI3iHWc'
    'mEY/rXScawVMah+1LdXFEHMjBVV2qEJDI15VjcK4ZXc0rIPTUreThCarXHT2Z+TQeDYr7o8wOw8Q'
    'AnXama6QjG0+KIb8GJi7CwcZAfnJO0DsayxKqZShbsuOKUpb7CupoNwO4QEc5Nxmd1dqIIcPfpM+'
    'lzEQcmiyJoxPn9hy7Z8T4z099GHu6VnkdOYf0RJkMfEncTvert7OeoV1vZVur6yxFH5QWBT7meOg'
    'R4XNSntF+lPDi3cGILVNMgfVwK3+q19swyBH3rUSaVuXjWVgSGQlTz+76KmddFOD5O6fG97BwQBD'
    'sFKE/+Xfg3Mu+VRDSn0+0iZ1JPoetEpAoYY0lk4=';
