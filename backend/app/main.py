from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import get_settings
from app.database import Base, make_engine
from app.routers import auth, expenses, health, receipts, stats
from app.seed import seed_demo_expenses, seed_demo_user


def create_app(database_url: str | None = None) -> FastAPI:
    settings = get_settings()

    @asynccontextmanager
    async def lifespan(app: FastAPI):
        engine = make_engine(database_url or settings.database_url)
        app.state.engine = engine
        Base.metadata.create_all(engine)
        seed_demo_user(engine, settings)
        if settings.seed_demo_data:
            seed_demo_expenses(engine, settings)
        yield
        engine.dispose()

    app = FastAPI(title="SpendSnap API", version="0.1.0", lifespan=lifespan)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origins,
        allow_methods=["*"],
        allow_headers=["*"],
    )
    app.include_router(auth.router)
    app.include_router(health.router)
    app.include_router(receipts.router)
    app.include_router(expenses.router)
    app.include_router(stats.router)
    return app


app = create_app()
