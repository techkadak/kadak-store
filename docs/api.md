# API Contracts

Catalog: `GET https://raw.githubusercontent.com/techkadak/kadakstore-oss/main/catalog/app-catalog.json`
Response: `{ generatedAt, apps: [{ slug, name, category, tag, description,
limit, guide[], iconUrl, emoji, dateAdded, trending, link, repo, apkUrl,
apkSizeBytes, latestVersion }] }`

Error model: NetworkFailure / ServerFailure / ParseFailure / StorageFailure.
Offline par last cached catalog dikhta hai. Admin/discovery API baad ke
phase mein server par banegi, auth ke saath.
