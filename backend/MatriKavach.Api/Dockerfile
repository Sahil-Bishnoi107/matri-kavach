FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
WORKDIR /src
COPY MatriKavach.Api.csproj ./
RUN dotnet restore
COPY . .
RUN dotnet publish MatriKavach.Api.csproj -c Release -o /app --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:9.0
# the git revision, shown by /api/health so the phone and the server can be matched: docker build --build-arg BUILD_REF=$(git rev-parse --short HEAD) .
ARG BUILD_REF=local
ENV BUILD_REF=$BUILD_REF
WORKDIR /app
COPY --from=build /app .
ENV ASPNETCORE_URLS=http://+:8080
EXPOSE 8080
ENTRYPOINT ["dotnet", "MatriKavach.Api.dll"]
