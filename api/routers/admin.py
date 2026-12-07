"""관리자 주소. 받아 넘기고 돌려주기만 합니다. 모든 주소는 get_admin_user 로 관리자를 확인합니다."""

from fastapi import APIRouter, Depends

from auth import AuthenticatedUser, get_admin_user

router = APIRouter(prefix="/admin", tags=["관리자"])


@router.get("/me")
def admin_me(user: AuthenticatedUser = Depends(get_admin_user)):
    return {"id": str(user.id), "email": user.email, "admin": True}
