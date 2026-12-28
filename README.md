# TicketSage

TicketSage est un assistant destiné aux équipes de support IT. Il répond en langage naturel aux questions courantes (mots de passe, droits d'accès, sauvegardes, Wi-Fi, mises à jour, incidents de sécurité) à partir de documents de référence, et cite pour chaque réponse le document et la page utilisés.

> **État du projet :** en cours de développement. Ce document décrit le fonctionnement cible.

## Contexte

Les techniciens du support répondent chaque jour aux mêmes questions. Les réponses existent dans la documentation, mais elles sont parfois longues à retrouver. TicketSage vise à réduire ce temps de recherche et à harmoniser les réponses.

## Fonctionnement

TicketSage repose sur une architecture RAG (*Retrieval-Augmented Generation*) : le modèle de langage rédige sa réponse à partir des passages retrouvés dans la documentation.

```mermaid
flowchart LR
    subgraph Ingestion
        PDF[Document PDF] --> N[Extraction et nettoyage] --> C[Chunking et métadonnées] --> E[Embeddings]
    end
    E --> V[(ChromaDB)]
    U[Technicien] -->|question| API[API FastAPI]
    API --> R[Retriever Top-K]
    V --> R
    R --> L[Prompt contrôlé et LLM]
    L -->|réponse et sources| API
    API --> P[(PostgreSQL)]
```

1. **Ingestion :** le PDF est extrait, nettoyé, puis découpé en chunks. Chaque chunk conserve ses métadonnées : nom du document, numéro de page et identifiant.
2. **Indexation :** les embeddings des chunks sont générés et stockés dans ChromaDB.
3. **Recherche :** les K chunks les plus proches de la question sont récupérés.
4. **Génération :** le LLM répond uniquement à partir de ces chunks. Si aucune information pertinente n'est trouvée, l'assistant le signale au lieu d'inventer une réponse.
5. **Traçabilité :** la question, la réponse et ses sources sont enregistrées dans l'historique de l'utilisateur.

## Corpus

Le document de référence est le *Guide d'hygiène informatique* de l'ANSSI, en 42 mesures (PDF en français, environ 70 pages). Il couvre notamment la sensibilisation, l'authentification, les postes de travail, le réseau, l'administration, le nomadisme, les mises à jour et la supervision.

Exemples de questions :

- Quelles règles appliquer pour les mots de passe ?
- Comment sécuriser le réseau Wi-Fi ?
- Quelle politique de sauvegarde adopter ?
- Comment protéger les postes nomades ?
- Que faire lors du départ d'un collaborateur ?

## Technologies

| Rôle | Technologie |
| --- | --- |
| API | FastAPI |
| Pipeline RAG | LangChain |
| Base vectorielle | ChromaDB |
| Base relationnelle | PostgreSQL |
| Authentification | JWT |
| Tests et couverture | pytest, pytest-cov |
| Conteneurisation | Docker, Docker Compose |

## API

| Méthode | Endpoint | Description | JWT requis |
| --- | --- | --- | :---: |
| `POST` | `/auth/register` | Inscrire un utilisateur | Non |
| `POST` | `/auth/login` | S'authentifier et obtenir un JWT | Non |
| `GET` | `/auth/me` | Consulter les informations de l'utilisateur connecté | Oui |
| `POST` | `/query` | Poser une question à l'assistant | Oui |
| `GET` | `/history` | Consulter son historique, avec pagination | Oui |
| `GET` | `/history/{id}` | Consulter le détail d'une de ses requêtes | Oui |

Un compte est **inactif par défaut** après l'inscription et doit être activé avant la première connexion. Chaque utilisateur n'a accès qu'à son propre historique.

## Modèle de données

Un utilisateur peut poser plusieurs questions ; chaque question appartient à un seul utilisateur.

```mermaid
erDiagram
    users ||--o{ queries : pose
    users {
        id id PK
        string email UK
        string hashed_password
        boolean is_active "false par défaut"
        datetime created_at
    }
    queries {
        id id PK
        id user_id FK
        text question
        text answer
        json sources "documents et pages"
        datetime created_at
    }
```

## Tests

Les tests sont répartis en deux dossiers :

- `tests/unit/` : extraction PDF, nettoyage, chunking, métadonnées, embeddings, recherche Top-K, hachage des mots de passe et validation des JWT.
- `tests/integration/` : inscription et connexion, comptes inactifs, routes protégées (401 et 403), `/query`, isolation de l'historique, pagination et persistance.

L'objectif est une couverture d'au moins 80 % sur les services, avec un rapport dans le terminal et en HTML.

## Déploiement

Docker Compose orchestre trois services : le backend FastAPI, ChromaDB et PostgreSQL. Des volumes persistants conservent les données des deux bases, et la configuration passe par des variables d'environnement.
