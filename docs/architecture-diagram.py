"""Generate architecture diagram PNG for spo-siteresources-template-package.

Uses the `diagrams` library (mingrammer/diagrams) with Azure-themed icons
for visual familiarity with readers working in the Microsoft 365 stack.

The main flow reads left-to-right across four clusters:
Design  ->  Package  ->  Source control  ->  Deploy.

Script names appear on the edges where they actually run, rather than in
a separate cluster.

Prerequisites:
    pip install diagrams
    # plus the `graphviz` system package (provides the `dot` binary)

Run:
    python architecture-diagram.py
    # Writes architecture-diagram.png next to this file.
"""

import os

from diagrams import Diagram, Cluster, Edge
from diagrams.azure.general import (
    Usericon,
    Templates,
    FolderBlank,
    Files,
    Toolbox,
)
from diagrams.azure.web import AppServices
from diagrams.onprem.vcs import Git


# Output next to this script regardless of cwd.
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "architecture-diagram")

graph_attr = {
    "fontsize": "14",
    "fontname": "Helvetica",
    "splines": "ortho",
    "nodesep": "0.55",
    "ranksep": "1.0",
    "pad": "0.3",
    "bgcolor": "white",
}

# Applied to each Cluster below to give the stage labels more visual weight.
cluster_attr = {
    "fontsize": "18",
    "fontname": "Helvetica-Bold",
    "labeljust": "l",
    "style": "rounded,filled",
}

node_attr = {
    "fontsize": "11",
    "fontname": "Helvetica",
}

edge_attr = {
    "fontsize": "10",
    "fontname": "Helvetica",
}

with Diagram(
    "SharePoint Online start page - export and apply",
    filename=OUT,
    outformat="png",
    show=False,
    direction="LR",
    graph_attr=graph_attr,
    node_attr=node_attr,
    edge_attr=edge_attr,
):
    with Cluster("Design", graph_attr=cluster_attr):
        owner = Usericon("Content owner")
        ref_site = AppServices("Reference site\n(SharePoint Online)")
        owner >> Edge(label="Design & approve") >> ref_site

    with Cluster("Package", graph_attr=cluster_attr):
        tpl = Templates("Template (.pnp)")
        assets = FolderBlank("Shared assets\n(logo, banner)")
        inputs = Files("sites.csv +\nsettings.json")
        # Dashed lines speak for themselves (referenced/supporting inputs), so the
        # edges are left unlabeled to avoid floating text next to the routing curves.
        assets >> Edge(style="dashed") >> tpl
        inputs >> Edge(style="dashed") >> tpl

    with Cluster("Source control", graph_attr=cluster_attr):
        repo = Git("Git repo")

    with Cluster("Deploy", graph_attr=cluster_attr):
        runner = Toolbox("Admin workstation /\nautomation runner")
        tgt1 = AppServices("Target site 1")
        tgt2 = AppServices("Target site 2")
        tgtn = AppServices("Target site N")

    # Cross-cluster flow; script names labeled on the edges where they run.
    ref_site >> Edge(label=" Export-StartPageTemplate.ps1 \n (Get-PnPSiteTemplate) ") >> tpl
    tpl >> Edge(label="commit") >> repo
    repo >> Edge(label="checkout") >> runner
    # Label the Apply script on the edge to Target site 1 so all three fan-out edges
    # anchor cleanly at the runner icon (the unlabeled edges previously routed through
    # the label's reserved space and appeared to start mid-air).
    runner >> Edge(label=" Apply-StartPageTemplate.ps1 \n (Invoke-PnPSiteTemplate) ") >> tgt1
    runner >> tgt2
    runner >> tgtn
