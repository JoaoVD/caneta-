import unittest

import receitas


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
