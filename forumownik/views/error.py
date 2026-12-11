from django.shortcuts import redirect, render
from django.views.decorators.cache import never_cache


def handle404(request, exception=None):
    return redirect("404")


@never_cache
def page404(request):
    return render(request, "404.html", {"authuser": request.user}, status=404)
