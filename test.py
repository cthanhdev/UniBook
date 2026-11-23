
import os
import requests

GITHUB_TOKEN = os.getenv("GITHUB_TOKEN")

SOURCE_REPO = "cthanhdev/Lecture_Lens"
TARGET_REPO = "cthanhdev/UniBook"

BASE_URL = "https://api.github.com"

HEADERS = {
    "Authorization": f"Bearer {GITHUB_TOKEN}",
    "Accept": "application/vnd.github+json",
    "X-GitHub-Api-Version": "2022-11-28"
}


def get_labels(repo):
    url = f"{BASE_URL}/repos/{repo}/labels"

    labels = []
    page = 1

    while True:
        response = requests.get(
            url,
            headers=HEADERS,
            params={"per_page": 100, "page": page}
        )
        response.raise_for_status()

        data = response.json()

        if not data:
            break

        labels.extend(data)
        page += 1

    return labels


def sync_labels(source_repo, target_repo):
    source_labels = get_labels(source_repo)

    print(f"Found {len(source_labels)} labels")

    for label in source_labels:
        name = label["name"]

        payload = {
            "new_name": name,
            "color": label["color"],
            "description": label.get("description") or ""
        }

        url = (
            f"{BASE_URL}/repos/{target_repo}/labels/"
            f"{requests.utils.quote(name, safe='')}"
        )

        response = requests.patch(
            url,
            headers=HEADERS,
            json=payload
        )

        if response.status_code == 404:
            create_url = f"{BASE_URL}/repos/{target_repo}/labels"

            response = requests.post(
                create_url,
                headers=HEADERS,
                json={
                    "name": name,
                    "color": label["color"],
                    "description": label.get("description") or ""
                }
            )

        response.raise_for_status()

        print(f"Synced: {name}")

    print("Label synchronization completed!")


if __name__ == "__main__":
    if not GITHUB_TOKEN:
        raise ValueError("Missing GITHUB_TOKEN environment variable")

    sync_labels(SOURCE_REPO, TARGET_REPO)
