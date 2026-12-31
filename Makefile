ENV_VAR = .env

all: up

$(ENV_VAR):
	@bash ./scripts/make_env.sh

build: $(ENV_VAR)
	@docker compose build --no-cache --pull

up: $(ENV_VAR)
	@docker compose up -d --build

down: $(ENV_VAR)
	@docker compose down

stop: $(ENV_VAR)
	@docker compose stop

start: $(ENV_VAR)
	@docker compose start

status: $(ENV_VAR)
	@docker compose ps

clean: $(ENV_VAR)
	@docker compose down

fclean: clean
	@docker compose down -v --rmi local

uninstall: $(ENV_VAR)
	@docker compose down -v --rmi all
	@rm -f $(ENV_VAR)

re:
	@$(MAKE) uninstall
	@$(MAKE) build
	@$(MAKE) all

.PHONY: all build up down stop start status clean fclean re uninstall
