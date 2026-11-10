"""Find the nearest Railway directory link without selecting another service."""
import os


def linked_service(config, cwd):
    projects = config.get("projects", {}) if isinstance(config, dict) else {}
    if not isinstance(projects, dict):
        return None
    here = os.path.realpath(cwd)
    matches = []
    for path, entry in projects.items():
        if not isinstance(path, str):
            continue
        base = os.path.realpath(path)
        if os.path.commonpath((here, base)) == base:
            matches.append((len(base), entry))
    if not matches:
        return None
    depth = max(size for size, _ in matches)
    nearest = [entry for size, entry in matches if size == depth]
    if any(entry != nearest[0] for entry in nearest[1:]):
        raise ValueError("conflicting Railway links resolve to this directory")
    if not isinstance(nearest[0], dict):
        raise ValueError("invalid Railway link for this directory")
    return nearest[0]
