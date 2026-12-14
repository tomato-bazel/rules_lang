"""Import the module //smoke:python_contract emits and check what it declares."""
import dataclasses
import enum
import importlib.util
import os
from pathlib import Path
import sys
import typing
import unittest


def load():
    path = Path(os.environ["TEST_SRCDIR"]) / os.environ["TEST_WORKSPACE"] / "smoke" / "contract.py"
    spec = importlib.util.spec_from_file_location("contract", path)
    module = importlib.util.module_from_spec(spec)
    # dataclasses resolves annotations through sys.modules[cls.__module__].
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


class PythonContractTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = load()

    def test_constants_and_private_names(self):
        self.assertEqual((self.m.ALLOW, self.m.DENY), ("allow", "deny"))
        self.assertEqual(self.m.LIMIT, 10)
        # Unexported declarations are spelled with a leading underscore, and so
        # are the references to them.
        self.assertEqual(self.m._limit, 10)
        self.assertFalse(hasattr(self.m, "limit"))
        self.assertEqual(self.m.DEFAULTS, {"capacity": 10, "ALLOW": "allow"})
        self.assertEqual(self.m.TAU, 6.283185307179586)

    def test_interfaces_are_frozen_dataclasses(self):
        config = self.m.Config(capacity=3, labels=["a"], weights={"a": 0.5}, mode=self.m.Mode.Strict)
        self.assertTrue(dataclasses.is_dataclass(config))
        with self.assertRaises(dataclasses.FrozenInstanceError):
            config.capacity = 4
        # Annotations name later declarations; they resolve once the module is loaded.
        self.assertEqual(
            typing.get_type_hints(self.m.Config, vars(self.m)),
            {"capacity": int, "labels": list[str], "weights": dict[str, float], "mode": self.m.Mode},
        )

    def test_enums_are_str_enums(self):
        self.assertTrue(issubclass(self.m.Mode, enum.Enum))
        self.assertIs(self.m.Mode("lenient"), self.m.Mode.Lenient)
        self.assertEqual(self.m.Mode.Strict, "strict")
        self.assertEqual([m.value for m in self.m.Mode], ["strict", "lenient"])

    def test_aliases_and_functions(self):
        self.assertEqual(self.m.Configs, list[self.m.Config])
        self.assertEqual(self.m.decide(True), "allow")
        self.assertEqual(self.m.decide(False), "deny")


if __name__ == "__main__":
    unittest.main()
