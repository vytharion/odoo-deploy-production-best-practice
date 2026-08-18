{
    "name": "Production Monitor",
    "version": "19.0.1.0.0",
    "summary": "Expose Prometheus /metrics endpoint + admin toggle for Odoo 19 production stacks",
    "description": (
        "Adds a lightweight /metrics endpoint scrape-able by Prometheus. "
        "Reports worker DB connection count, queue-job backlog size (if the queue_job "
        "addon is installed), and per-model row counts for a small allowlist configured "
        "in Settings > Technical > Production Monitor."
    ),
    "author": "vytharion",
    "website": "https://github.com/vytharion/odoo-deploy-production-best-practice",
    "license": "LGPL-3",
    "category": "Technical",
    "depends": ["base", "web"],
    "data": [
        "security/ir.model.access.csv",
        "views/res_config_settings_views.xml",
    ],
    "installable": True,
    "application": False,
    "auto_install": False,
}
