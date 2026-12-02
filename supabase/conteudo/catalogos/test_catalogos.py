import unittest

import receitas
import repdb


class ReceitasTest(unittest.TestCase):
    def test_catalogo_e_variado_e_mantem_metadados(self):
        fichas = receitas.fichas()
        self.assertEqual(len(fichas), 200)
        self.assertEqual(len({f.codigo for f in fichas}), 200)
        self.assertEqual(len({frozenset(f.ingredientes) for f in fichas}), 200)
        for momento in ("cafe", "lanche_manha", "almoco", "lanche", "jantar", "ceia"):
            self.assertTrue(any(momento in f.momentos for f in fichas))
            self.assertTrue(any(momento in f.momentos and "vegano" in f.padroes for f in fichas))
        self.assertTrue(any(f.leve and f.economica for f in fichas))
        self.assertTrue(any(not f.economica for f in fichas))

    def test_alergenos_e_proteina_sao_derivados_dos_ingredientes(self):
        ficha = next(f for f in receitas.fichas() if {"frango", "arroz", "cenoura"} <= f.ingredientes.keys())
        self.assertEqual(ficha.padroes, ("onivoro",))
        self.assertEqual(ficha.proteina, 20)
        self.assertEqual(ficha.alergenos, ())
        self.assertTrue(ficha.leve)
        porcao_normal = next(
            f for f in receitas.fichas() if {"frango", "integral", "brocolis"} <= f.ingredientes.keys()
        )
        self.assertEqual(porcao_normal.proteina, 32)
        leite = next(f for f in receitas.fichas() if "iogurte" in f.ingredientes)
        self.assertIn("leite", leite.alergenos)
        self.assertIn("lactose", leite.alergenos)
        self.assertNotIn("vegano", leite.padroes)

    def test_sql_preserva_revisoes(self):
        sql = receitas.gerar_sql()
        self.assertIn("on conflict (codigo) do nothing", sql)
        self.assertEqual(sql.count("'rascunho'"), 200)
        self.assertNotIn("'revisado'", sql)


class RepDBTest(unittest.TestCase):
    def fonte(self):
        return [
            {
                "id": f"{classe}-{i}", "name_en": f"Exercise {i}", "category": "strength",
                "difficulty": "beginner", "body_part": ("chest", "back", "core")[i % 3],
                "is_bodyweight": equipamento is None, "equipment": equipamento,
                "images": {"flat": {"main": f"images/flat/{classe}-{i}.webp"}},
            }
            for classe, equipamento in [("livre", None), ("casa", "dumbbell"), ("academia", "cable")]
            for i in range(48)
        ]

    def test_selecao_tem_cotas_e_e_deterministica(self):
        fonte = self.fonte()
        a = repdb.selecionar(fonte)
        self.assertEqual(a, repdb.selecionar(list(reversed(fonte))))
        self.assertEqual(len(a), 100)
        self.assertEqual(len({f["id"] for f in a}), 100)
        for local, cota in repdb.COTAS.items():
            self.assertEqual(sum(f["local_proposto"] == local for f in a), cota)

    def test_exclui_amostra_paga_e_movimento_avancado(self):
        fonte = self.fonte()
        fonte[0]["images"]["flat"]["main"] = "premium-samples/amostra.webp"
        fonte[1]["difficulty"] = "advanced"
        ids = {f["id"] for f in repdb.selecionar(fonte)}
        self.assertTrue({fonte[0]["id"], fonte[1]["id"]}.isdisjoint(ids))

    def test_movimentos_com_apoio_especializado_saem_das_cotas_domesticas(self):
        self.assertEqual(repdb.categoria({
            "id": "bench-dips", "name_en": "Bench Dips", "is_bodyweight": True,
        }), "academia")
        self.assertEqual(repdb.categoria({
            "id": "incline-push-up", "name_en": "Incline Push-Up", "is_bodyweight": True,
            "instructions_en": ["Place your hands on a bench."],
        }), "academia")
        self.assertEqual(repdb.categoria({
            "id": "dumbbell-bench-press", "equipment": "dumbbell",
        }), "academia")
        self.assertEqual(repdb.categoria({
            "id": "captains-chair-knee-raise", "name_en": "Captain's Chair Knee Raise", "is_bodyweight": True,
        }), "academia")
        self.assertEqual(repdb.categoria({
            "id": "wall-push-ups", "name_en": "Wall Push Ups", "is_bodyweight": True,
        }), "casa_sem_equipamento")

    def test_catalogo_inicial_exclui_movimentos_de_pescoco_e_arremessos(self):
        fonte = self.fonte()
        fonte.insert(0, {
            **fonte[0], "id": "a-neck-flexion", "name_en": "Neck Flexion",
        })
        fonte.insert(0, {
            **fonte[1], "id": "a-medicine-ball-side-throw", "name_en": "Medicine Ball Side Throw",
            "is_bodyweight": False, "equipment": "medicine_ball",
        })
        ids = {f["id"] for f in repdb.selecionar(fonte)}
        self.assertNotIn("a-neck-flexion", ids)
        self.assertNotIn("a-medicine-ball-side-throw", ids)

    def test_converte_somente_ficha_editorial_completa_e_valida(self):
        fonte = self.fonte()
        primeira = repdb.selecionar(fonte)[0]
        valida = {
            **primeira, "nome_pt_br": "Flexão de teste", "descricao_pt_br": "Descrição de teste.",
            "grupo": "empurrar", "locais": primeira["local_proposto"], "niveis": "iniciante",
            "contraindicacoes": "nenhuma", "series": "2", "repeticoes": "8", "descanso_s": "60",
            "ilustracao_url": "https://midia.exemplo.invalid/treinos/figura.webp", "alternativa_codigo": "flexao-parede",
        }
        with self.assertRaises(ValueError):
            repdb.gerar_sql([primeira], fonte, "midia.exemplo.invalid")
        with self.assertRaises(ValueError):
            repdb.gerar_sql([valida], fonte, "outro.exemplo.invalid")
        sql = repdb.gerar_sql([valida], fonte, "midia.exemplo.invalid")
        self.assertIn("'rascunho'", sql)
        self.assertNotIn("Exercise ", sql)
        self.assertIn("where exercicios.status = 'rascunho'", sql)

    def test_primeira_importacao_nao_tem_ilustracoes_publicaveis(self):
        sql = repdb.carregar_rascunhos(self.fonte())
        self.assertEqual(sql.count("null, null, 'rascunho'"), 100)
        self.assertIn("on conflict (codigo) do nothing", sql)
